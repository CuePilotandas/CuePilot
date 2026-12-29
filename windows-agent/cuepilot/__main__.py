import uvicorn
from .config import HOST,PORT
from .api import app
if __name__=="__main__":
    print(f"CuePilot API: http://{HOST}:{PORT}")
    uvicorn.run(app,host=HOST,port=PORT)
