(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3IinDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·DNP3 帧层
 * 功能 (Function)       :
 *   DNP3 内部指示（IIN）双字节解码：把 16 个状态位翻成可判定的标志。
 *   IIN 是响应帧里唯一的"设备自述状态"，不解析它就只能看到"命令没生效"，
 *   无法区分是设备忙、参数错、对象不支持还是缓冲溢出。
 *   两个字节的位义完全不同，且 bit 顺序是"低位在前"（b0 是最低位），
 *   按显示顺序读会把 DEVICE_RESTART 读成保留位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.2.5 节 表 4-9（IIN 位定义）、第 4.3.1 节
 *                         （IIN 在响应中的位置）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 输入两字节，第一字节为 IIN1、第二字节为 IIN2；不做严重度判决，只给建议等级
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   nIin1 第一字节 [0..255]；nIin2 第二字节 [0..255]
// 计算口径 / formula:
//   IIN1: b0 广播 b1 类1事件 b2 类2 b3 类3 b4 需对时 b5 本地控制 b6 设备故障 b7 重启
//   IIN2: b0 功能码不支持 b1 对象未知 b2 参数错 b3 事件缓冲溢出 b4 正在执行
//         b5 组态损坏 b6/b7 保留
//   nSevHint: 3=需立即处理(故障/重启/组态损坏) 2=需关注(参数错/溢出/不支持) 1=提示
// 调用示例 / usage:
//   bOk := FC_DL_Dnp3IinDecode(nIin1 := nB1, nIin2 := nB2, bRestart => bR,
//           bTrouble => bT, bObjUnknown => bOU, nSevHint => nSv);
// 扫描周期 / 每收一条响应一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dnp3IinDecode : BOOL
VAR_INPUT
    nIin1 : INT;
    nIin2 : INT;
END_VAR
VAR_OUTPUT
    bBroadcast   : BOOL;
    bClass1      : BOOL;
    bClass2      : BOOL;
    bClass3      : BOOL;
    bNeedTime    : BOOL;
    bLocalControl: BOOL;
    bDeviceTrouble: BOOL;
    bRestart     : BOOL;
    bFuncUnsupported: BOOL;
    bObjUnknown  : BOOL;
    bParamError  : BOOL;
    bEventOverflow: BOOL;
    bBusy        : BOOL;
    bConfigCorrupt: BOOL;
    nSevHint     : INT;
    bOk          : BOOL;
END_VAR
VAR
    nAny1 : INT;
    nAny2 : INT;
END_VAR

bBroadcast := FALSE;
bClass1 := FALSE;
bClass2 := FALSE;
bClass3 := FALSE;
bNeedTime := FALSE;
bLocalControl := FALSE;
bDeviceTrouble := FALSE;
bRestart := FALSE;
bFuncUnsupported := FALSE;
bObjUnknown := FALSE;
bParamError := FALSE;
bEventOverflow := FALSE;
bBusy := FALSE;
bConfigCorrupt := FALSE;
nSevHint := 0;
bOk := FALSE;

IF (nIin1 >= 0) AND (nIin1 <= 255) AND (nIin2 >= 0) AND (nIin2 <= 255) THEN
    // 段 1｜IIN1 八位（低位在前）
    bBroadcast := ((nIin1 MOD 2) = 1);
    bClass1 := (((nIin1 / 2) MOD 2) = 1);
    bClass2 := (((nIin1 / 4) MOD 2) = 1);
    bClass3 := (((nIin1 / 8) MOD 2) = 1);
    bNeedTime := (((nIin1 / 16) MOD 2) = 1);
    bLocalControl := (((nIin1 / 32) MOD 2) = 1);
    bDeviceTrouble := (((nIin1 / 64) MOD 2) = 1);
    bRestart := (((nIin1 / 128) MOD 2) = 1);

    // 段 2｜IIN2 八位
    bFuncUnsupported := ((nIin2 MOD 2) = 1);
    bObjUnknown := (((nIin2 / 2) MOD 2) = 1);
    bParamError := (((nIin2 / 4) MOD 2) = 1);
    bEventOverflow := (((nIin2 / 8) MOD 2) = 1);
    bBusy := (((nIin2 / 16) MOD 2) = 1);
    bConfigCorrupt := (((nIin2 / 32) MOD 2) = 1);

    // 段 3｜严重度提示：只给建议，不替上层做联锁决策
    nAny1 := 0;
    nAny2 := 0;
    IF bDeviceTrouble OR bRestart OR bConfigCorrupt THEN
        nSevHint := 3;
    ELSIF bParamError OR bEventOverflow OR bFuncUnsupported OR bObjUnknown THEN
        nSevHint := 2;
    ELSIF bNeedTime OR bLocalControl OR bBusy THEN
        nSevHint := 1;
    END_IF;
    bOk := TRUE;
END_IF;

FC_DL_Dnp3IinDecode := bOk;
END_FUNCTION
