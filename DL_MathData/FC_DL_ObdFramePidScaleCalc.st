(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ObdFramePidScaleCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·车辆诊断与标定
 * 功能 (Function)       :
 *   OBD-II（SAE J1979）PID 原始字节→工程量换算：
 *      0x0C 转速 =(256A+B)/4；0x0D 车速 =A；0x05 冷却液温度 =A−40；
 *      0x10 空气流量 =(256A+B)/100；0x11 节气门 =A·100/255；0x0B 进气压力 =A kPa。
 *      最容易错的是"温度类统一 −40"与"百分比类除以 255 而不是 256"：
 *      用 256 会让 100% 永远到不了，标定表尾差 1 个单位，长跑后判故障。
 *      表外 PID 一律回 bSupported=FALSE，禁止猜公式。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : PID 0~255、数据字节 A/B（0~255）；输出工程值与单位码
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nPid             : INT                        ｜ PID 编号 0~255
// [IN  ] nA               : INT                        ｜ 数据字节 A 0~255
// [IN  ] nB               : INT                        ｜ 数据字节 B 0~255
// [OUT ] fValue           : REAL                       ｜ 工程量
// [OUT ] iUnitCode        : INT                        ｜ 1 rpm 2 km/h 3 °C 4 g/s 5 % 6 kPa
// [OUT ] bSupported       : BOOL                       ｜ 已实现 PID
// 计算口径 / formula: 0x0C:(256A+B)/4 rpm；0x0D:A；0x05:A−40 °C；0x10:(256A+B)/100 g/s；0x11:A·100/255 %
// 调用示例 / usage:
//   bOk := FC_DL_ObdFramePidScaleCalc(nPid := 16#0C, nA := 26, nB := 0,
//           fValue => fV, iUnitCode => iU);
//   // 期望输出: fValue=1664.0 iUnitCode=1
// 扫描周期 / scan:  随报文到达事件处理；纯函数无状态，调用周期由通信任务决定（典型 1~10 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ObdFramePidScaleCalc : BOOL
VAR_INPUT
    nPid             : INT                       ;  // PID 编号 0~255 / PID
    nA               : INT                       ;  // 数据字节 A 0~255 / Data byte A
    nB               : INT                       ;  // 数据字节 B 0~255 / Data byte B
END_VAR
VAR_OUTPUT
    fValue           : REAL                      ;  // 工程量 / Engineering value
    iUnitCode        : INT                       ;  // 1 rpm 2 km/h 3 °C 4 g/s 5 % 6 kPa / Unit code
    bSupported       : BOOL                      ;  // 已实现 PID / Supported PID
END_VAR

IF (nPid < 0) OR (nPid > 255) OR (nA < 0) OR (nA > 255) OR (nB < 0) OR (nB > 255) THEN
    fValue := 0.0; iUnitCode := 0; bSupported := FALSE;
    FC_DL_ObdFramePidScaleCalc := FALSE;
    RETURN;
END_IF;

bSupported := TRUE;
fValue := 0.0;
iUnitCode := 0;

CASE nPid OF
    16#05:
        fValue := INT_TO_REAL(nA) - 40.0; iUnitCode := 3;
    16#0B:
        fValue := INT_TO_REAL(nA); iUnitCode := 6;
    16#0C:
        fValue := INT_TO_REAL(nA * 256 + nB) / 4.0; iUnitCode := 1;
    16#0D:
        fValue := INT_TO_REAL(nA); iUnitCode := 2;
    16#0F:
        fValue := INT_TO_REAL(nA) - 40.0; iUnitCode := 3;
    16#10:
        fValue := INT_TO_REAL(nA * 256 + nB) / 100.0; iUnitCode := 4;
    16#11, 16#2F:
        fValue := INT_TO_REAL(nA) * 100.0 / 255.0; iUnitCode := 5;
ELSE
    bSupported := FALSE; iUnitCode := 0;
END_CASE;

FC_DL_ObdFramePidScaleCalc := bSupported;

END_FUNCTION
