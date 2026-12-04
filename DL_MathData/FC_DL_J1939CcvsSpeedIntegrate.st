(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1939CcvsSpeedIntegrate
 * 类型 (Type)           : FC（纯函数，按调用周期给出增量）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·J1939 车辆参数组
 * 功能 (Function)       :
 *   解析 CCVS（PGN 65265）车轮基车速：16 位、1/256 km/h 每 bit，并折算本周期
 *   行驶里程增量。分辨率 1/256 是全库最容易被四舍五入吃掉的一位——先转 REAL 再
 *   除 256，不要先除 256 取整；低速（<1 km/h）时整数截断会让里程停走。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-71 第 5.3.11 节
 *                         CCVS（SPN 84 车轮基车速、SPN 85 巡航控制状态）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 累计里程由上层对 rDeltaKm 累加，本 FC 无状态
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nB2,nB3 : 车速低/高字节，小端
//   rCycleSec : 本次调用的实际间隔 [s]，必须传实测值，不能用标称周期
// 计算口径 / formula:
//   v = raw / 256 [km/h]；ds = v * t / 3600 [km]
//   0xFFFF / 0xFFFE 为不可用/故障，输出 0 并置 bValid=FALSE
// 调用示例 / usage:
//   bOk := FC_DL_J1939CcvsSpeedIntegrate(nB2 := aD[2], nB3 := aD[3],
//           rCycleSec := rDt, rSpeedKph => rV, rDeltaKm => rDs);
// 扫描周期 / 每收到一帧 CCVS（典型 100 ms）；rCycleSec 传实测间隔
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_J1939CcvsSpeedIntegrate : BOOL
VAR_INPUT
    nB2       : INT;    // 车速低字节 [0..255]
    nB3       : INT;    // 车速高字节 [0..255]
    rCycleSec : REAL;   // 采样间隔 [s]
END_VAR
VAR_OUTPUT
    rSpeedKph  : REAL;   // 车速 [km/h]
    rDeltaKm   : REAL;   // 本周期里程增量 [km]
    nRawSpeed  : INT;    // 原始值 [0..65535]
    bPlausible : BOOL;   // 在 0..250 km/h 合理带内
END_VAR
VAR
    rRaw : REAL;
END_VAR

// 段 1｜预置
rSpeedKph := 0.0;
rDeltaKm := 0.0;
nRawSpeed := 0;
bPlausible := FALSE;

// 段 2｜守卫
IF (nB2 < 0) OR (nB2 > 255) OR (nB3 < 0) OR (nB3 > 255) THEN
    FC_DL_J1939CcvsSpeedIntegrate := FALSE;
    RETURN;
END_IF;
IF (rCycleSec <= 0.0) OR (rCycleSec > 10.0) THEN
    FC_DL_J1939CcvsSpeedIntegrate := FALSE;   // 间隔异常不做积分，避免里程飞车
    RETURN;
END_IF;

// 段 3｜装配与分辨率
nRawSpeed := nB2 + nB3 * 256;
IF nRawSpeed >= 65534 THEN
    FC_DL_J1939CcvsSpeedIntegrate := FALSE;   // 不可用 / 故障
    RETURN;
END_IF;
rRaw := INT_TO_REAL(nRawSpeed);
rSpeedKph := rRaw / 256.0;

// 段 4｜里程增量
rDeltaKm := rSpeedKph * rCycleSec / 3600.0;

// 段 5｜合理性（含 250 km/h 上限，非道路机械取 60 时由上层改判）
IF (rSpeedKph >= 0.0) AND (rSpeedKph <= 250.0) THEN
    bPlausible := TRUE;
END_IF;
FC_DL_J1939CcvsSpeedIntegrate := TRUE;
END_FUNCTION
