import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fluttertoast/fluttertoast.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: WebViewPage(),
    );
  }
}

class WebViewPage extends StatefulWidget {
  const WebViewPage({super.key});

  @override
  State<WebViewPage> createState() => _WebViewPageState();
}

class _WebViewPageState extends State<WebViewPage> {
  InAppWebViewController? controller;
  PullToRefreshController? pullToRefreshController;

  final String url = "https://mazonn.com";

  double progress = 0;
  bool isOffline = false;

  @override
  void initState() {
    super.initState();

    pullToRefreshController = PullToRefreshController(
      options: PullToRefreshOptions(
        color: Colors.blue,
      ),
      onRefresh: () async {
        if (controller != null) {
          controller!.reload();
        }
      },
    );

    _checkInternet();
  }

  Future<void> _checkInternet() async {
    var result = await Connectivity().checkConnectivity();
    setState(() {
      isOffline = result == ConnectivityResult.none;
    });
  }

  Future<bool> _onBack() async {
    if (controller != null) {
      bool canGoBack = await controller!.canGoBack();
      if (canGoBack) {
        controller!.goBack();
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onBack,
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              if (!isOffline)
                InAppWebView(
                  initialUrlRequest: URLRequest(
                    url: WebUri(url),
                  ),

                  initialOptions: InAppWebViewGroupOptions(
                    crossPlatform: InAppWebViewOptions(
                      javaScriptEnabled: true,
                      useShouldOverrideUrlLoading: true,
                      mediaPlaybackRequiresUserGesture: false,
                    ),
                  ),

                  pullToRefreshController: pullToRefreshController,

                  onWebViewCreated: (ctrl) {
                    controller = ctrl;
                  },

                  shouldOverrideUrlLoading:
                      (controller, navigationAction) async {
                    var uri = navigationAction.request.url;

                    if (uri != null &&
                        !uri.toString().startsWith(url)) {
                      Fluttertoast.showToast(
                        msg: "External link blocked",
                      );
                      return NavigationActionPolicy.CANCEL;
                    }

                    return NavigationActionPolicy.ALLOW;
                  },

                  onLoadStart: (controller, url) {
                    setState(() {
                      isOffline = false;
                    });
                  },

                  onLoadStop: (controller, url) async {
                    pullToRefreshController?.endRefreshing();
                  },

                  onProgressChanged: (controller, p) {
                    setState(() {
                      progress = p / 100;
                    });
                  },

                  onLoadError: (controller, url, code, message) {
                    setState(() {
                      isOffline = true;
                    });
                  },
                ),

              if (progress < 1.0)
                LinearProgressIndicator(value: progress),

              if (isOffline)
                Container(
                  color: Colors.white,
                  width: double.infinity,
                  height: double.infinity,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.wifi_off,
                          size: 80,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "No Internet Connection",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: () async {
                            await _checkInternet();
                            controller?.reload();
                          },
                          child: const Text("Retry"),
                        )
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}