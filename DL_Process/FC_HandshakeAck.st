(*==============================================================================
 * 组件名称 (Component)  : FC_HandshakeAck
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   请求/完成/报错握手清请求；bClrReq 供请求方清请求，返回值表示握手仍在进行中。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bReq           : BOOL                   请求
//   bDone          : BOOL                   完成
//   bError         : BOOL                   报错
//   bClrReq        : BOOL                   TRUE=请求方应清请求
// 计算口径 / formula: 完成或报错时通知清请求；进行中返回 TRUE
// 调用示例 / usage:
//   bOk := FC_HandshakeAck(TRUE, TRUE, TRUE);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_HandshakeAck : BOOL
VAR_INPUT
    bReq : BOOL;   // 请求
    bDone : BOOL;   // 完成
    bError : BOOL;   // 报错
END_VAR
VAR_OUTPUT
    bClrReq : BOOL;   // TRUE=请求方应清请求
END_VAR
    bClrReq := bReq AND (bDone OR bError);
    FC_HandshakeAck := bReq AND (NOT bDone) AND (NOT bError);
END_FUNCTION
