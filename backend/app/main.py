import os, uuid, json
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Optional
from fastapi import FastAPI, Depends, HTTPException, UploadFile, File, Header
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import OAuth2PasswordBearer
from pydantic import BaseModel, EmailStr, Field
from sqlalchemy import create_engine, String, DateTime, ForeignKey, Text, Boolean, Integer
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, sessionmaker, Session
from passlib.context import CryptContext
from jose import jwt, JWTError
from dotenv import load_dotenv

load_dotenv()
APP_NAME=os.getenv('APP_NAME','SVR SmartFill AI')
SECRET=os.getenv('JWT_SECRET','dev-only-change-me')
ALGO='HS256'; EXPIRE=int(os.getenv('JWT_EXPIRE_MINUTES','720'))
DB=os.getenv('DATABASE_URL','sqlite:///./smartfill.db')
connect_args={'check_same_thread':False} if DB.startswith('sqlite') else {}
engine=create_engine(DB,connect_args=connect_args,pool_pre_ping=True)
SessionLocal=sessionmaker(bind=engine,autoflush=False,autocommit=False)
pwd=CryptContext(schemes=['bcrypt'],deprecated='auto'); oauth=OAuth2PasswordBearer(tokenUrl='/api/auth/login')
UPLOAD=Path(os.getenv('UPLOAD_DIR','./.local_data/uploads')).resolve(); UPLOAD.mkdir(parents=True,exist_ok=True)
MAX_MB=int(os.getenv('MAX_UPLOAD_MB','20'))

class Base(DeclarativeBase): pass
class User(Base):
    __tablename__='users'; id:Mapped[str]=mapped_column(String,primary_key=True,default=lambda:str(uuid.uuid4())); email:Mapped[str]=mapped_column(String,unique=True,index=True); name:Mapped[str]=mapped_column(String); password_hash:Mapped[str]=mapped_column(String); created_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc))
class Org(Base):
    __tablename__='organizations'; id:Mapped[str]=mapped_column(String,primary_key=True,default=lambda:str(uuid.uuid4())); name:Mapped[str]=mapped_column(String); owner_id:Mapped[str]=mapped_column(ForeignKey('users.id')); plan:Mapped[str]=mapped_column(String,default='free'); created_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc))
class Member(Base):
    __tablename__='members'; id:Mapped[str]=mapped_column(String,primary_key=True,default=lambda:str(uuid.uuid4())); org_id:Mapped[str]=mapped_column(ForeignKey('organizations.id'),index=True); user_id:Mapped[str]=mapped_column(ForeignKey('users.id'),index=True); role:Mapped[str]=mapped_column(String,default='staff')
class Profile(Base):
    __tablename__='profiles'; id:Mapped[str]=mapped_column(String,primary_key=True,default=lambda:str(uuid.uuid4())); org_id:Mapped[str]=mapped_column(ForeignKey('organizations.id'),index=True); label:Mapped[str]=mapped_column(String); fields_json:Mapped[str]=mapped_column(Text,default='{}'); updated_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc),onupdate=lambda:datetime.now(timezone.utc))
class Document(Base):
    __tablename__='documents'; id:Mapped[str]=mapped_column(String,primary_key=True,default=lambda:str(uuid.uuid4())); org_id:Mapped[str]=mapped_column(ForeignKey('organizations.id'),index=True); profile_id:Mapped[Optional[str]]=mapped_column(String,nullable=True); filename:Mapped[str]=mapped_column(String); storage_name:Mapped[str]=mapped_column(String); mime:Mapped[str]=mapped_column(String); extracted_text:Mapped[str]=mapped_column(Text,default=''); status:Mapped[str]=mapped_column(String,default='needs_review'); created_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc))
class Template(Base):
    __tablename__='templates'; id:Mapped[str]=mapped_column(String,primary_key=True,default=lambda:str(uuid.uuid4())); org_id:Mapped[str]=mapped_column(ForeignKey('organizations.id'),index=True); title:Mapped[str]=mapped_column(String); category:Mapped[str]=mapped_column(String,default='general'); schema_json:Mapped[str]=mapped_column(Text,default='[]'); created_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc))
class FormRecord(Base):
    __tablename__='form_records'; id:Mapped[str]=mapped_column(String,primary_key=True,default=lambda:str(uuid.uuid4())); org_id:Mapped[str]=mapped_column(ForeignKey('organizations.id'),index=True); template_id:Mapped[Optional[str]]=mapped_column(String,nullable=True); title:Mapped[str]=mapped_column(String); data_json:Mapped[str]=mapped_column(Text,default='{}'); status:Mapped[str]=mapped_column(String,default='draft'); created_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc))
class Audit(Base):
    __tablename__='audit_events'; id:Mapped[str]=mapped_column(String,primary_key=True,default=lambda:str(uuid.uuid4())); org_id:Mapped[str]=mapped_column(String,index=True); user_id:Mapped[str]=mapped_column(String); action:Mapped[str]=mapped_column(String); detail:Mapped[str]=mapped_column(Text,default=''); created_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc))
Base.metadata.create_all(engine)

def db():
    s=SessionLocal()
    try: yield s
    finally: s.close()
class RegisterIn(BaseModel): name:str=Field(min_length=2,max_length=100); email:EmailStr; password:str=Field(min_length=10,max_length=128); organization:str=Field(min_length=2,max_length=120)
class LoginIn(BaseModel): email:EmailStr; password:str
class ProfileIn(BaseModel): label:str; fields:dict
class TemplateIn(BaseModel): title:str; category:str='general'; fields:list[dict]
class FormIn(BaseModel): title:str; template_id:Optional[str]=None; data:dict; status:str='draft'
class MemberIn(BaseModel): email:EmailStr; role:str=Field(pattern='^(admin|manager|staff|viewer)$')

def token_for(u): return jwt.encode({'sub':u.id,'exp':datetime.now(timezone.utc)+timedelta(minutes=EXPIRE)},SECRET,algorithm=ALGO)
def current_user(token:str=Depends(oauth),s:Session=Depends(db)):
    try: uid=jwt.decode(token,SECRET,algorithms=[ALGO]).get('sub')
    except JWTError: raise HTTPException(401,'Invalid or expired session')
    u=s.get(User,uid)
    if not u: raise HTTPException(401,'Account not found')
    return u
def org_context(user:User=Depends(current_user),s:Session=Depends(db),x_org_id:Optional[str]=Header(None)):
    q=s.query(Member).filter(Member.user_id==user.id)
    if x_org_id: q=q.filter(Member.org_id==x_org_id)
    m=q.first()
    if not m: raise HTTPException(403,'No organization access')
    return m
def require_admin(m=Depends(org_context)):
    if m.role not in ('owner','admin'): raise HTTPException(403,'Admin role required')
    return m
def audit(s,org,user,action,detail=''):
    s.add(Audit(org_id=org,user_id=user,action=action,detail=detail)); s.commit()

app=FastAPI(title=APP_NAME,version='5.0.0',description='Multi-tenant SaaS API for secure document-assisted form filling.')
origins=[x.strip() for x in os.getenv('CORS_ORIGINS','*').split(',')]
app.add_middleware(CORSMiddleware,allow_origins=['*'] if '*' in origins else origins,allow_credentials=True,allow_methods=['*'],allow_headers=['*'])
@app.get('/api/health')
def health(): return {'status':'ok','product':APP_NAME,'version':'5.0.0'}
@app.post('/api/auth/register')
def register(x:RegisterIn,s:Session=Depends(db)):
    if s.query(User).filter(User.email==x.email.lower()).first(): raise HTTPException(409,'Email already registered')
    u=User(email=x.email.lower(),name=x.name,password_hash=pwd.hash(x.password)); s.add(u); s.flush()
    o=Org(name=x.organization,owner_id=u.id,plan='free'); s.add(o); s.flush(); s.add(Member(org_id=o.id,user_id=u.id,role='owner')); s.commit()
    return {'access_token':token_for(u),'token_type':'bearer','user':{'id':u.id,'name':u.name,'email':u.email},'organization':{'id':o.id,'name':o.name,'role':'owner','plan':o.plan}}
@app.post('/api/auth/login')
def login(x:LoginIn,s:Session=Depends(db)):
    u=s.query(User).filter(User.email==x.email.lower()).first()
    if not u or not pwd.verify(x.password,u.password_hash): raise HTTPException(401,'Incorrect email or password')
    m=s.query(Member).filter(Member.user_id==u.id).first(); o=s.get(Org,m.org_id) if m else None
    return {'access_token':token_for(u),'token_type':'bearer','user':{'id':u.id,'name':u.name,'email':u.email},'organization':{'id':o.id,'name':o.name,'role':m.role,'plan':o.plan} if o else None}
@app.get('/api/me')
def me(u=Depends(current_user),m=Depends(org_context),s:Session=Depends(db)):
    o=s.get(Org,m.org_id); return {'id':u.id,'name':u.name,'email':u.email,'organization':o.name,'organization_id':o.id,'role':m.role,'plan':o.plan}
@app.get('/api/dashboard')
def dashboard(m=Depends(org_context),s:Session=Depends(db)):
    oid=m.org_id
    return {'profiles':s.query(Profile).filter_by(org_id=oid).count(),'documents':s.query(Document).filter_by(org_id=oid).count(),'templates':s.query(Template).filter_by(org_id=oid).count(),'forms':s.query(FormRecord).filter_by(org_id=oid).count(),'needs_review':s.query(Document).filter_by(org_id=oid,status='needs_review').count(),'plan':s.get(Org,oid).plan}
@app.get('/api/profiles')
def profiles(m=Depends(org_context),s:Session=Depends(db)):
    return [{'id':p.id,'label':p.label,'fields':json.loads(p.fields_json),'updated_at':p.updated_at.isoformat()} for p in s.query(Profile).filter_by(org_id=m.org_id).all()]
@app.post('/api/profiles')
def save_profile(x:ProfileIn,m=Depends(org_context),u=Depends(current_user),s:Session=Depends(db)):
    p=Profile(org_id=m.org_id,label=x.label,fields_json=json.dumps(x.fields,ensure_ascii=False)); s.add(p); s.commit(); audit(s,m.org_id,u.id,'profile.created',p.label); return {'id':p.id,'label':p.label}
@app.put('/api/profiles/{pid}')
def update_profile(pid:str,x:ProfileIn,m=Depends(org_context),s:Session=Depends(db)):
    p=s.query(Profile).filter_by(id=pid,org_id=m.org_id).first()
    if not p: raise HTTPException(404,'Profile not found')
    p.label=x.label; p.fields_json=json.dumps(x.fields,ensure_ascii=False); s.commit(); return {'ok':True}
@app.post('/api/documents')
async def upload_document(file:UploadFile=File(...),m=Depends(org_context),u=Depends(current_user),s:Session=Depends(db)):
    if not file.filename or Path(file.filename).suffix.lower() not in ('.pdf','.png','.jpg','.jpeg','.webp'): raise HTTPException(415,'Only PDF and image files are supported')
    data=await file.read()
    if len(data)>MAX_MB*1024*1024: raise HTTPException(413,'File too large')
    safe=f'{uuid.uuid4().hex}{Path(file.filename).suffix.lower()}'; path=UPLOAD/safe; path.write_bytes(data)
    text=''
    try:
        if path.suffix=='.pdf':
            from pypdf import PdfReader
            text='\n'.join(page.extract_text() or '' for page in PdfReader(str(path)).pages)
        else:
            import pytesseract
            from PIL import Image
            text=pytesseract.image_to_string(Image.open(path),lang='eng+hin')
    except Exception as e: text=f'[OCR_PENDING] {type(e).__name__}: Configure Tesseract/PDF OCR dependencies.'
    d=Document(org_id=m.org_id,filename=file.filename,storage_name=safe,mime=file.content_type or 'application/octet-stream',extracted_text=text,status='needs_review'); s.add(d); s.commit(); audit(s,m.org_id,u.id,'document.uploaded',file.filename)
    return {'id':d.id,'filename':d.filename,'status':d.status,'extracted_text':text,'review_required':True}
@app.get('/api/documents')
def documents(m=Depends(org_context),s:Session=Depends(db)):
    return [{'id':d.id,'filename':d.filename,'status':d.status,'created_at':d.created_at.isoformat(),'text_preview':d.extracted_text[:240]} for d in s.query(Document).filter_by(org_id=m.org_id).order_by(Document.created_at.desc()).all()]
@app.post('/api/templates')
def create_template(x:TemplateIn,m=Depends(org_context),u=Depends(current_user),s:Session=Depends(db)):
    t=Template(org_id=m.org_id,title=x.title,category=x.category,schema_json=json.dumps(x.fields,ensure_ascii=False)); s.add(t); s.commit(); audit(s,m.org_id,u.id,'template.created',x.title); return {'id':t.id}
@app.get('/api/templates')
def templates(m=Depends(org_context),s:Session=Depends(db)):
    return [{'id':t.id,'title':t.title,'category':t.category,'fields':json.loads(t.schema_json)} for t in s.query(Template).filter_by(org_id=m.org_id).all()]
@app.post('/api/forms')
def create_form(x:FormIn,m=Depends(org_context),u=Depends(current_user),s:Session=Depends(db)):
    if x.status not in ('draft','review','approved','archived'): raise HTTPException(422,'Invalid form status')
    f=FormRecord(org_id=m.org_id,template_id=x.template_id,title=x.title,data_json=json.dumps(x.data,ensure_ascii=False),status=x.status); s.add(f); s.commit(); audit(s,m.org_id,u.id,'form.created',x.title); return {'id':f.id,'status':f.status}
@app.get('/api/forms')
def forms(m=Depends(org_context),s:Session=Depends(db)):
    return [{'id':f.id,'title':f.title,'data':json.loads(f.data_json),'status':f.status,'created_at':f.created_at.isoformat()} for f in s.query(FormRecord).filter_by(org_id=m.org_id).order_by(FormRecord.created_at.desc()).all()]
@app.get('/api/team')
def team(m=Depends(require_admin),s:Session=Depends(db)):
    return [{'id':x.id,'user_id':x.user_id,'email':s.get(User,x.user_id).email,'name':s.get(User,x.user_id).name,'role':x.role} for x in s.query(Member).filter_by(org_id=m.org_id).all()]
@app.post('/api/team')
def invite_member(x:MemberIn,m=Depends(require_admin),s:Session=Depends(db)):
    u=s.query(User).filter_by(email=x.email.lower()).first()
    if not u: raise HTTPException(404,'User must create an account before being added')
    if s.query(Member).filter_by(org_id=m.org_id,user_id=u.id).first(): raise HTTPException(409,'Already a member')
    item=Member(org_id=m.org_id,user_id=u.id,role=x.role); s.add(item); s.commit(); return {'id':item.id,'role':item.role}
@app.get('/api/billing/plans')
def plans(): return {'currency':'INR','plans':[{'id':'free','name':'Free','price':0,'limits':{'members':1,'documents_month':30}},{'id':'starter','name':'Starter','price':499,'limits':{'members':3,'documents_month':300}},{'id':'business','name':'Business','price':1499,'limits':{'members':15,'documents_month':2000}},{'id':'enterprise','name':'Enterprise','price':None,'limits':{'members':'custom','documents_month':'custom'}}],'note':'Payment gateway not connected; plan changes are admin/provider controlled.'}
@app.get('/api/audit')
def audit_events(m=Depends(require_admin),s:Session=Depends(db)):
    return [{'action':a.action,'detail':a.detail,'created_at':a.created_at.isoformat()} for a in s.query(Audit).filter_by(org_id=m.org_id).order_by(Audit.created_at.desc()).limit(100).all()]
