package com.room13.horror;

import android.app.Activity;
import android.os.Bundle;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Color;
import android.graphics.RectF;
import android.view.MotionEvent;
import android.view.View;
import android.view.WindowManager;

public class MainActivity extends Activity {
 @Override public void onCreate(Bundle savedInstanceState) {
  super.onCreate(savedInstanceState);
  getWindow().setFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN, WindowManager.LayoutParams.FLAG_FULLSCREEN);
  GameView game = new GameView();
  game.setSystemUiVisibility(View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY);
  setContentView(game);
 }
 class GameView extends View {
  Paint p=new Paint(3); boolean started=false,hasKey=false,opened=false,shadow=false; int battery=100,turns=0; String message="الغرفة صامتة... أكثر مما ينبغي.";
  GameView(){super(MainActivity.this);setLayerType(View.LAYER_TYPE_SOFTWARE,null);}
  void paint(Canvas c,int color){p.setColor(color);p.setStyle(Paint.Style.FILL);}
  void rect(Canvas c,float l,float t,float r,float b,int color){paint(c,color);c.drawRect(l,t,r,b,p);}
  void text(Canvas c,String s,float x,float y,float size,int color){paint(c,color);p.setTextSize(size);p.setTextAlign(Paint.Align.CENTER);c.drawText(s,x,y,p);}
  @Override protected void onDraw(Canvas c){
   super.onDraw(c);float w=getWidth(),h=getHeight();c.save();c.scale(w/800f,h/450f);
   rect(c,0,0,800,450,Color.rgb(5,6,9));
   paint(c,Color.rgb(24,25,31));c.drawRect(25,35,775,405,p);
   rect(c,25,35,775,95,Color.rgb(13,14,18));
   rect(c,25,290,775,405,Color.rgb(35,30,36));
   for(int x=40;x<780;x+=70)rect(c,x,292,x+2,405,Color.rgb(52,44,51));
   rect(c,105,115,300,255,Color.rgb(8,16,29));paint(c,Color.rgb(48,49,58));p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(12);c.drawRect(105,115,300,255,p);p.setStyle(Paint.Style.FILL);rect(c,200,115,205,255,Color.rgb(48,49,58));rect(c,105,183,300,188,Color.rgb(48,49,58));
   rect(c,570,150,710,290,Color.rgb(52,37,29));paint(c,Color.rgb(22,18,20));p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(9);c.drawRect(570,150,710,290,p);p.setStyle(Paint.Style.FILL);paint(c,Color.rgb(169,143,86));c.drawCircle(600,225,7,p);
   rect(c,330,280,520,335,Color.rgb(42,37,45));rect(c,350,263,425,283,Color.rgb(119,109,119));
   if(shadow&&!opened){paint(c,Color.rgb(2,2,3));c.drawOval(595,140,690,305,p);rect(c,615,205,670,320,Color.rgb(2,2,3));}
   text(c,"ROOM 13",400,28,20,Color.LTGRAY);text(c,"البطارية "+battery+"%",680,28,16,Color.LTGRAY);
   if(!started){rect(c,0,0,800,450,0xee030305);text(c,"ROOM 13",400,175,58,Color.rgb(190,176,190));text(c,"استيقظت في غرفة لا تتذكر دخولها",400,220,22,Color.WHITE);button(c,"ابدأ اللعبة",300,270,500,330); }
   else {String[] labels={"النافذة","السرير","الباب","المصباح"};for(int i=0;i<4;i++)button(c,20+i*195,345,205+i*195,410,labels[i]);rect(c,50,55,750,98,0xdd08080b);text(c,message,400,82,18,Color.WHITE);}
   c.restore();
  }
  void button(Canvas c,float l,float t,float r,float b,String label){paint(c,Color.rgb(54,39,51));c.drawRoundRect(new RectF(l,t,r,b),10,10,p);paint(c,Color.rgb(132,94,121));p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(2);c.drawRoundRect(new RectF(l,t,r,b),10,10,p);p.setStyle(Paint.Style.FILL);text(c,label,(l+r)/2,(t+b)/2+6,18,Color.WHITE);}
  @Override public boolean onTouchEvent(MotionEvent e){if(e.getAction()!=MotionEvent.ACTION_UP)return true;float x=e.getX()*800/getWidth(),y=e.getY()*450/getHeight();
   if(!started){started=true;message="فتّش الغرفة واعثر على مفتاح الباب.";}
   else if(y>340){int choice=(int)(x/200);if(choice==0)message="خلف النافذة ظلام لا نهاية له.";if(choice==1){if(!hasKey){hasKey=true;message="وجدت مفتاحًا صدئًا تحت الوسادة!";}else message="سمعت حركة داخل السرير.";}if(choice==2){if(hasKey){opened=true;shadow=false;message="فتح الباب. نهاية الفصل التجريبي!";}else message="الباب مقفل. تحتاج مفتاحًا.";}if(choice==3){if(battery>0){battery=Math.max(0,battery-8);message="المصباح كشف ظلًا قرب الباب.";}else message="نفدت البطارية.";}turns++;if(turns>=3&&!opened)shadow=true;}
   invalidate();return true;
  }
 }
}