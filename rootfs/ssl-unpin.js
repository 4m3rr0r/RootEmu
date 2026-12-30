'use strict';
/*
 * RootEmu bundled SSL pinning bypass (Frida).
 *
 * Covers the common Java/Kotlin and native pinning layers used by most apps:
 *   - SSLContext TrustManager / X509TrustManager
 *   - OkHttp CertificatePinner (OkHttp 3/4/5 + check$okhttp)
 *   - OkHttp / HttpsURLConnection hostname verification
 *   - WebView SSL errors
 *   - Native BoringSSL verification hooks (Flutter, Cronet, gRPC, etc.) when exported
 *
 * Hardened apps that use custom/native TLS (e.g. Facebook's Fizz) or anti-Frida
 * checks may need app-specific hooks or tools such as HTTP Toolkit / Medusa.
 * Use only on apps you are authorized to test.
 */

function log(msg) {
  console.log('[rootemu-unpin] ' + msg);
}

function safe(label, fn) {
  try {
    fn();
  } catch (e) {
    log(label + ' skipped: ' + e);
  }
}

function hookOverloads(cls, name) {
  try {
    var m = cls[name];
    if (!m) return false;
    var list = m.overloads || [];
    list.forEach(function (ov) {
      ov.implementation = function () {
        log(cls.$className + '.' + name + ' bypassed');
      };
    });
    return list.length > 0;
  } catch (e) {
    return false;
  }
}

Java.perform(function () {
  safe('SSLContext TrustManager', function () {
    var X509TrustManager = Java.use('javax.net.ssl.X509TrustManager');
    var TrustAll = Java.registerClass({
      name: 'com.rootemu.unpin.TrustAll',
      implements: [X509TrustManager],
      methods: {
        checkClientTrusted: function () {},
        checkServerTrusted: function () {},
        getAcceptedIssuers: function () { return []; }
      }
    });
    var SSLContext = Java.use('javax.net.ssl.SSLContext');
    var init = SSLContext.init.overload(
      '[Ljavax.net.ssl.KeyManager;',
      '[Ljavax.net.ssl.TrustManager;',
      'java.security.SecureRandom'
    );
    init.implementation = function (km, tm, sr) {
      log('SSLContext.init -> TrustAll (KeyManager preserved for mTLS)');
      return init.call(this, km, Java.array('javax.net.ssl.TrustManager', [TrustAll.$new()]), sr);
    };
  });

  safe('X509TrustManager', function () {
    var X509TrustManager = Java.use('javax.net.ssl.X509TrustManager');
    X509TrustManager.checkServerTrusted.overloads.forEach(function (ov) {
      ov.implementation = function () { log('checkServerTrusted bypassed'); };
    });
    X509TrustManager.checkClientTrusted.overloads.forEach(function (ov) {
      ov.implementation = function () { log('checkClientTrusted bypassed'); };
    });
  });

  safe('OkHttp CertificatePinner', function () {
    var Pinner = Java.use('okhttp3.CertificatePinner');
    hookOverloads(Pinner, 'check');
    try {
      hookOverloads(Pinner, 'check$okhttp');
    } catch (e) {}
  });

  safe('OkHttp HostnameVerifier', function () {
    var OkHV = Java.use('okhttp3.internal.tls.OkHostnameVerifier');
    OkHV.verify.overloads.forEach(function (ov) {
      ov.implementation = function () { return true; };
    });
  });

  safe('HttpsURLConnection hostname verifier', function () {
    var HV = Java.use('javax.net.ssl.HostnameVerifier');
    var AllHostnames = Java.registerClass({
      name: 'com.rootemu.unpin.AllHostnames',
      implements: [HV],
      methods: {
        verify: function () { return true; }
      }
    });
    var HUC = Java.use('javax.net.ssl.HttpsURLConnection');
    HUC.setDefaultHostnameVerifier.implementation = function (v) {
      log('setDefaultHostnameVerifier -> permissive');
      return HUC.setDefaultHostnameVerifier(AllHostnames.$new());
    };
    HUC.setHostnameVerifier.implementation = function (v) {
      log('setHostnameVerifier -> permissive');
      return HUC.setHostnameVerifier(AllHostnames.$new());
    };
  });

  safe('WebView SSL errors', function () {
    var WebViewClient = Java.use('android.webkit.WebViewClient');
    WebViewClient.onReceivedSslError.implementation = function (view, handler, error) {
      log('WebViewClient.onReceivedSslError -> proceed');
      handler.proceed();
    };
  });

  safe('TrustManagerImpl', function () {
    var TM = Java.use('com.android.org.conscrypt.TrustManagerImpl');
    // checkTrusted(String, byte[][], String) returns List<X509Certificate>.
    // Letting the original run would validate against pins, so return a
    // clean accepted chain by delegating to the unverified chain parser is
    // complex; the SSLContext hook above already replaces the default TM.
  });

  safe('Native BoringSSL', function () {
    var findGlobal = Module.findGlobalExportByName || function (n) { return Module.findExportByName(null, n); };
    var customVerify = findGlobal('SSL_CTX_set_custom_verify');
    if (customVerify) {
      Interceptor.attach(customVerify, {
        onEnter: function (args) {
          args[1] = ptr(0);
          args[2] = NULL;
        }
      });
      log('hooked SSL_CTX_set_custom_verify');
    }
    var setVerify = findGlobal('SSL_CTX_set_verify');
    if (setVerify) {
      Interceptor.attach(setVerify, {
        onEnter: function (args) {
          args[1] = ptr(0);
          args[2] = NULL;
        }
      });
      log('hooked SSL_CTX_set_verify');
    }
  });
});

log('SSL unpinning hooks installed');
