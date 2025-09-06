import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';

class BluetoothPage extends StatefulWidget {
  const BluetoothPage({super.key});

  @override
  State<BluetoothPage> createState() => _BluetoothPageState();
}

class _BluetoothPageState extends State<BluetoothPage> with TickerProviderStateMixin {
  BluetoothAdapterState _bluetoothState = BluetoothAdapterState.unknown;
  List<BluetoothDevice> _devicesList = [];
  List<BluetoothDevice> _connectedDevices = [];
  bool _isScanning = false;
  StreamSubscription<List<ScanResult>>? _scanSubscription;
  BluetoothDevice? _connectedDevice;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late AnimationController _scanAnimationController;
  late Animation<double> _scanAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _scanAnimationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _scanAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scanAnimationController,
      curve: Curves.easeInOut,
    ));

    _initializeBluetooth();
    _animationController.forward();
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    _animationController.dispose();
    _scanAnimationController.dispose();
    super.dispose();
  }

  Future<void> _initializeBluetooth() async {
    try {
      // 권한 요청
      await _requestPermissions();

      // 블루투스 상태 확인
      _bluetoothState = await FlutterBluePlus.adapterState.first;

      // 블루투스 상태 변화 감지
      FlutterBluePlus.adapterState.listen((BluetoothAdapterState state) {
        if (mounted) {
          setState(() {
            _bluetoothState = state;
          });
        }
      });

      // 연결된 기기 목록 가져오기
      _getConnectedDevices();

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print('❌ 블루투스 초기화 실패: $e');
      if (mounted) {
        _showErrorSnackBar('블루투스 초기화에 실패했습니다.');
      }
    }
  }

  Future<void> _requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.bluetoothAdvertise,
      Permission.location,
    ].request();

    // 권한이 거부된 경우 처리
    bool hasAllPermissions = statuses.values.every(
          (status) => status == PermissionStatus.granted || status == PermissionStatus.limited,
    );

    if (!hasAllPermissions) {
      _showErrorSnackBar('블루투스 사용을 위해 필요한 권한이 부족합니다.');
    }
  }

  Future<void> _getConnectedDevices() async {
    try {
      _connectedDevices = await FlutterBluePlus.connectedDevices;
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print('❌ 연결된 기기 조회 실패: $e');
    }
  }

  Future<void> _enableBluetooth() async {
    try {
      if (await FlutterBluePlus.isSupported == false) {
        _showErrorSnackBar('이 기기는 블루투스를 지원하지 않습니다.');
        return;
      }

      await FlutterBluePlus.turnOn();
    } catch (e) {
      print('❌ 블루투스 활성화 실패: $e');
      _showErrorSnackBar('블루투스 활성화에 실패했습니다.');
    }
  }

  Future<void> _startScan() async {
    if (_isScanning) return;

    setState(() {
      _isScanning = true;
      _devicesList.clear();
    });

    _scanAnimationController.repeat();

    try {
      // 스캔 시작
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 15),
        androidUsesFineLocation: true,
      );

      // 스캔 결과 구독
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        if (mounted) {
          final devices = <BluetoothDevice>[];
          for (ScanResult result in results) {
            if (!devices.any((device) => device.remoteId == result.device.remoteId)) {
              devices.add(result.device);
            }
          }
          setState(() {
            _devicesList = devices;
          });
        }
      });

      // 스캔 완료 감지
      FlutterBluePlus.isScanning.listen((scanning) {
        if (mounted && !scanning && _isScanning) {
          setState(() {
            _isScanning = false;
          });
          _scanAnimationController.stop();
        }
      });

    } catch (e) {
      print('❌ 스캔 실패: $e');
      _showErrorSnackBar('기기 검색에 실패했습니다.');
      setState(() {
        _isScanning = false;
      });
      _scanAnimationController.stop();
    }
  }

  Future<void> _stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
      _scanSubscription?.cancel();
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
      _scanAnimationController.stop();
    } catch (e) {
      print('❌ 스캔 중지 실패: $e');
    }
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      _showLoadingDialog('${device.platformName.isNotEmpty ? device.platformName : "Unknown"}에 연결 중...');

      await device.connect(timeout: const Duration(seconds: 15));

      if (mounted) {
        Navigator.pop(context); // 로딩 다이얼로그 닫기
        setState(() {
          _connectedDevice = device;
        });
        await _getConnectedDevices();

        _showSuccessSnackBar('${device.platformName.isNotEmpty ? device.platformName : "Unknown"}에 연결되었습니다!');
      }
    } catch (e) {
      print('❌ 연결 실패: $e');
      if (mounted) {
        Navigator.pop(context); // 로딩 다이얼로그 닫기
        _showErrorSnackBar('연결에 실패했습니다: $e');
      }
    }
  }

  Future<void> _disconnect(BluetoothDevice device) async {
    try {
      await device.disconnect();
      if (mounted) {
        setState(() {
          if (_connectedDevice?.remoteId == device.remoteId) {
            _connectedDevice = null;
          }
        });
        await _getConnectedDevices();
        _showSuccessSnackBar('연결이 해제되었습니다.');
      }
    } catch (e) {
      print('❌ 연결 해제 실패: $e');
      _showErrorSnackBar('연결 해제에 실패했습니다.');
    }
  }

  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          '촉각 기기 연결',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF1F2937),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_bluetoothState == BluetoothAdapterState.on)
            IconButton(
              icon: AnimatedBuilder(
                animation: _scanAnimation,
                builder: (context, child) {
                  return Transform.rotate(
                    angle: _scanAnimation.value * 2 * 3.14159,
                    child: Icon(
                      _isScanning ? Icons.bluetooth_searching : Icons.refresh,
                      color: _isScanning ? Colors.blue : const Color(0xFF1F2937),
                    ),
                  );
                },
              ),
              onPressed: _isScanning ? _stopScan : _startScan,
            ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          children: [
            // 블루투스 상태 카드
            _buildBluetoothStatusCard(),

            // 연결된 기기들
            if (_connectedDevices.isNotEmpty) ..._buildConnectedDeviceCards(),

            // 기기 목록
            Expanded(
              child: _bluetoothState == BluetoothAdapterState.on
                  ? _buildDeviceList()
                  : _buildBluetoothDisabledMessage(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBluetoothStatusCard() {
    final isOn = _bluetoothState == BluetoothAdapterState.on;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isOn
                  ? Colors.blue.withOpacity(0.1)
                  : Colors.grey.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.bluetooth,
              color: isOn ? Colors.blue : Colors.grey,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOn ? '블루투스 활성화됨' : '블루투스 비활성화됨',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isOn ? const Color(0xFF1F2937) : Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isOn
                      ? '촉각 기기를 검색할 수 있습니다'
                      : '블루투스를 활성화해주세요',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          if (!isOn)
            ElevatedButton(
              onPressed: _enableBluetooth,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('활성화'),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildConnectedDeviceCards() {
    return _connectedDevices.map((device) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF059669), Color(0xFF047857)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF059669).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.check_circle,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '연결됨',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  device.platformName.isNotEmpty ? device.platformName : 'Unknown Device',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => _disconnect(device),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.2),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('해제'),
          ),
        ],
      ),
    )).toList();
  }

  Widget _buildDeviceList() {
    return Column(
      children: [
        // 섹션 헤더
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Text(
                '사용 가능한 기기',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              const Spacer(),
              if (_isScanning)
                Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      '검색 중...',
                      style: TextStyle(
                        color: Colors.blue,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),

        // 기기 목록
        Expanded(
          child: _devicesList.isNotEmpty
              ? ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _devicesList.length,
            itemBuilder: (context, index) => _buildDeviceCard(_devicesList[index]),
          )
              : _buildEmptyState(),
        ),
      ],
    );
  }

  Widget _buildDeviceCard(BluetoothDevice device) {
    final isConnected = _connectedDevices.any((d) => d.remoteId == device.remoteId);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isConnected ? Border.all(color: Colors.green, width: 2) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            isConnected ? Icons.bluetooth_connected : Icons.bluetooth,
            color: isConnected ? Colors.green : Colors.blue,
            size: 24,
          ),
        ),
        title: Text(
          device.platformName.isNotEmpty ? device.platformName : 'Unknown Device',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          device.remoteId.toString(),
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
            fontFamily: 'monospace',
          ),
        ),
        trailing: isConnected
            ? const Icon(Icons.check_circle, color: Colors.green)
            : IconButton(
          icon: const Icon(Icons.link),
          onPressed: () => _connectToDevice(device),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(
            Icons.bluetooth_disabled,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            '기기를 찾을 수 없습니다',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '촉각 기기를 켜고 새로고침을 눌러주세요',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBluetoothDisabledMessage() {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bluetooth_disabled,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 24),
          Text(
            '블루투스가 비활성화되어 있습니다',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            '촉각 기기와 연결하려면\n블루투스를 활성화해주세요',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: _enableBluetooth,
            icon: const Icon(Icons.bluetooth),
            label: const Text('블루투스 활성화'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}