(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Cjt188CtrlFrameClassify
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（CJ/T 188 户用计量仪表（水/热/气表））
 * 功能 (Function)       :
 *   CJ/T 188 控制码分类：bit7 为方向（1 = 从站应答，0 = 主站请求），
 *   低 7 位区分读计量数据 / 读地址 / 写数据 / 阀控 / 异常应答。
 *   把"应答"当"请求"解会重复下发指令，把"异常应答"当正常数据会灌进错计量值。

 * 溯源 (Origin)         : 道莅自研 · 依据 CJ/T 188.1 户用计量仪表数据传输技术条件 控制码定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 控制码 1 字节；输出方向、功能类、是否异常应答
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byCtrl    : BYTE                   ｜ 控制码
// [OUT ] bFromSlave : BOOL                  ｜ TRUE = 从站应答（bit7=1）
// [OUT ] nFunc      : INT                   ｜ 1 读计量 2 读地址 3 写数据 4 阀控/密钥 5 异常 0 未知
// [OUT ] bException : BOOL                  ｜ TRUE = 异常应答
// [OUT ] nLowBits   : INT                   ｜ 低 7 位原值（便于对表）
// 计算口径 / formula:
//   bFromSlave = bit7 ；nLowBits = byCtrl AND 0x7F
//   0x01 读计量；0x02 读地址；0x04 写数据；0x08 阀控/密钥；0x00 空
//   异常应答：低 7 位 = 0x01 且 bit7 置位，或低 7 位落在 0x40..0x7F
// 调用示例 / usage:
//   nF := FC_DL_Cjt188CtrlFrameClassify(byCtrl := 16#91,
//           bFromSlave => bS, nFunc => nF, bException => bE, nLowBits => nL);
//     // 0x91 → 从站应答，读计量，异常（低 7 位 0x11 视为异常应答）
// 扫描周期 / scan: 每收发一帧时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Cjt188CtrlFrameClassify : INT
VAR_INPUT
    byCtrl: BYTE;      // 控制码
END_VAR
VAR_OUTPUT
    bFromSlave: BOOL;  // 方向
    nFunc     : INT;   // 功能类
    bException: BOOL;  // 异常应答
    nLowBits  : INT;   // 低 7 位
END_VAR
VAR CONSTANT
    DL_80 : BYTE := 16#80;
    DL_7F : BYTE := 16#7F;
END_VAR

bFromSlave := FALSE;
nFunc := 0;
bException := FALSE;
nLowBits := BYTE_TO_INT(byCtrl AND DL_7F);

// 段 1｜方向
IF (byCtrl AND DL_80) <> 16#00 THEN
    bFromSlave := TRUE;
END_IF;

// 段 2｜功能类（低 7 位）
IF nLowBits = 1 THEN
    nFunc := 1;
ELSIF nLowBits = 2 THEN
    nFunc := 2;
ELSIF nLowBits = 4 THEN
    nFunc := 3;
ELSIF nLowBits = 8 THEN
    nFunc := 4;
ELSE
    nFunc := 0;
END_IF;

// 段 3｜异常应答：应答方向且低 7 位不在正常功能集合内即视为异常
IF bFromSlave THEN
    IF nLowBits <> 1 AND nLowBits <> 2 AND nLowBits <> 4 AND nLowBits <> 8 THEN
        bException := TRUE;
        nFunc := 5;
    END_IF;
END_IF;
FC_DL_Cjt188CtrlFrameClassify := nFunc;

END_FUNCTION
