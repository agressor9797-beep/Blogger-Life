package com.bloggerlife.studio;
import android.app.Activity;
import android.os.Bundle;
import android.view.View;
import android.webkit.*;
import android.net.Uri;
import java.io.IOException;

public final class Studio extends Activity {
    private WebView web;
    private static final String ORIGIN="https://appassets.androidplatform.net/";
    private void fullscreen(){
        getWindow().getDecorView().setSystemUiVisibility(
            View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY|View.SYSTEM_UI_FLAG_FULLSCREEN|View.SYSTEM_UI_FLAG_HIDE_NAVIGATION);
    }
    @Override public void onCreate(Bundle state){
        super.onCreate(state);
        web=new WebView(this);
        web.setBackgroundColor(0xff182738);
        WebSettings settings=web.getSettings();
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        web.setWebViewClient(new WebViewClient(){
            @Override public boolean shouldOverrideUrlLoading(WebView w,WebResourceRequest r){return true;}
            @Override public WebResourceResponse shouldInterceptRequest(WebView w,WebResourceRequest r){
                Uri u=r.getUrl();
                String file=u.getLastPathSegment();
                if(file==null || !u.toString().equals(ORIGIN+file) || !file.matches("[A-Za-z0-9._-]+"))return null;
                String type=file.endsWith(".json")?"application/json":file.endsWith(".webp")?"image/webp":file.endsWith(".js")?"application/javascript":file.endsWith(".glb")?"model/gltf-binary":
                    file.endsWith(".css")?"text/css":file.endsWith(".woff2")?"font/woff2":"text/html";
                try{return new WebResourceResponse(type,file.endsWith(".webp")||file.endsWith(".glb")||file.endsWith(".woff2")?null:"UTF-8",getAssets().open(file));}
                catch(IOException e){return null;}
            }
        });
        setContentView(web);
        fullscreen();
        web.loadUrl(ORIGIN+"index.html");
    }
    @Override public void onWindowFocusChanged(boolean focused){super.onWindowFocusChanged(focused);if(focused)fullscreen();}
    @Override protected void onPause(){web.onPause();super.onPause();}
    @Override protected void onResume(){super.onResume();web.onResume();}
    @Override protected void onDestroy(){web.destroy();super.onDestroy();}
}
