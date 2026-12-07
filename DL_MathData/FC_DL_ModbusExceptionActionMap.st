(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusExceptionActionMap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·Modbus 异常处置
 * 功能 (Function)       :
 *   把 Modbus 异常响应码翻译成"下一步该干什么"，而不是只翻译成人话。
 *   现场最常见的误处置是：所有异常一律重试三次。但异常码本身已经区分了
 *   "重试有用"和"重试有害"两类——
 *     0x04 从站故障 / 0x05 确认 / 0x06 从站忙 → 重试有效（事务性）；
 *     0x01 非法功能 / 0x02 非法地址 / 0x03 非法数据值 → 重试一百次也一样失败，
 *       继续重试只会把扫描周期拖垮，还会污染通信统计；
 *     0x07 负确认 / 0x08 存储奇偶错 → 需要人工维护，重试会掩盖故障；
 *     0x0A/0x0B 网关类 → 病根在下游链路，必须切链路或降级，重试只会加剧拥塞。
 *   本件输出 动作码 + 是否可重试 + 建议退避基数 + 是否需告警上报，供调度器直接分支。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 应用协议规范
 *                         V1.1b3 第 7 章（Exception Responses 码表）与第 6.7 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 只给建议，不自行重试；未定义异常码一律按"不可判定"上报
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nCode    : INT ｜ 异常码 0..255（0x80 位已剥离后的低 7 位）
// [OUT] nAction  : INT ｜ 1=立即重试 2=退避重试 3=检查功能码支持 4=检查地址映射
//                        5=检查数据范围/数量 6=停机报警待维护 7=切备用链路
//                        8=查网关下游 0=未知
// [OUT] bRetryable : BOOL｜ 重试是否可能成功
// [OUT] nBackoffMs : INT ｜ 建议首次退避毫秒（0=不重试）
// [OUT] bAlarm     : BOOL｜ 是否必须上报报警（而非静默重试）
// [OUT] nSeverity  : INT ｜ 1 提示 2 警告 3 严重
// [OUT] bKnown     : BOOL｜ 是否为规范定义的异常码
// 计算口径 / formula: 码表直接映射，见 CASE 分支；未定义码 → nAction=0, bAlarm=TRUE
// 调用示例 / usage:
//   bOk := FC_DL_ModbusExceptionActionMap(nCode := nExc, nAction => nAct,
//            bRetryable => bRt, nBackoffMs => nBo, bAlarm => bAl, nSeverity => nSv,
//            bKnown => bKn);
//   IF bRt THEN 排队重试(延时 := nBo); ELSE 标记该点故障(码 := nAct); END_IF
// 扫描周期 / scan:  收到异常响应时单次调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusExceptionActionMap : BOOL
VAR_INPUT
    nCode : INT;
END_VAR
VAR_OUTPUT
    nAction    : INT;
    bRetryable : BOOL;
    nBackoffMs : INT;
    bAlarm     : BOOL;
    nSeverity  : INT;
    bKnown     : BOOL;
END_VAR

nAction    := 0;
bRetryable := FALSE;
nBackoffMs := 0;
bAlarm     := FALSE;
nSeverity  := 1;
bKnown     := FALSE;

// 段 1｜输入收敛：只接受 1..255，0 不是合法异常码（0 表示"无异常"）
IF (nCode < 1) OR (nCode > 255) THEN
    FC_DL_ModbusExceptionActionMap := FALSE;
    RETURN;
END_IF;

// 段 2｜码表映射
CASE nCode OF
    1:   // 非法功能：功能码不被支持，或从站固件版本低
        nAction := 3; bRetryable := FALSE; nBackoffMs := 0;
        bAlarm := TRUE; nSeverity := 2; bKnown := TRUE;
    2:   // 非法数据地址：地址或"地址+数量"越界
        nAction := 4; bRetryable := FALSE; nBackoffMs := 0;
        bAlarm := TRUE; nSeverity := 2; bKnown := TRUE;
    3:   // 非法数据值：数量超限或值不在允许集合
        nAction := 5; bRetryable := FALSE; nBackoffMs := 0;
        bAlarm := TRUE; nSeverity := 2; bKnown := TRUE;
    4:   // 从站设备故障：内部错误，事务性，可重试
        nAction := 2; bRetryable := TRUE; nBackoffMs := 200;
        bAlarm := TRUE; nSeverity := 3; bKnown := TRUE;
    5:   // 确认：长事务处理中，需等待完成
        nAction := 2; bRetryable := TRUE; nBackoffMs := 500;
        bAlarm := FALSE; nSeverity := 1; bKnown := TRUE;
    6:   // 从站忙：轮询过快或从站被其他主站占用
        nAction := 2; bRetryable := TRUE; nBackoffMs := 1000;
        bAlarm := FALSE; nSeverity := 1; bKnown := TRUE;
    7:   // 负确认：程序功能无法执行
        nAction := 6; bRetryable := FALSE; nBackoffMs := 0;
        bAlarm := TRUE; nSeverity := 3; bKnown := TRUE;
    8:   // 存储奇偶错：需维护
        nAction := 6; bRetryable := FALSE; nBackoffMs := 0;
        bAlarm := TRUE; nSeverity := 3; bKnown := TRUE;
    10:  // 网关路径不可用：网关配置错或上游链路断
        nAction := 8; bRetryable := TRUE; nBackoffMs := 2000;
        bAlarm := TRUE; nSeverity := 3; bKnown := TRUE;
    11:  // 网关目标设备无响应：下游从站掉站
        nAction := 7; bRetryable := TRUE; nBackoffMs := 2000;
        bAlarm := TRUE; nSeverity := 3; bKnown := TRUE;
ELSE
    // 0x09 及厂商自定义：不能假设可重试，按"未知"上报
    nAction := 0; bRetryable := FALSE; nBackoffMs := 0;
    bAlarm := TRUE; nSeverity := 2; bKnown := FALSE;
END_CASE;

FC_DL_ModbusExceptionActionMap := bKnown;
END_FUNCTION
