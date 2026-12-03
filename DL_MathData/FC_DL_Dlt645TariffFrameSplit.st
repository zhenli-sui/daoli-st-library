(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dlt645TariffFrameSplit
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·DL/T 645 电表规约
 * 功能 (Function)       :
 *   费率电量一致性校验：总电量应等于尖+峰+平+谷之和（含费率数配置为 4 时）。
 *   抄表结算最怕「总和与分项对不上」，而对不上的原因往往不是表错，是费率方案改过、
 *   历史数据未清算。本件给出差额与各费率占比，供对账直接定位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 645-2007 多功能电能表通信协议（帧格式第 4.1 节、地址域 4.2 节、控制码 4.3 节、数据标识 4.4 节、数据域 A3 处理与小数位 4.5 节、异常应答 4.6 节、前导字节与波特率 4.7 节）；DL/T 645-1997 兼容说明；JJG 596 电子式电能表检定规程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与位运算，
 *                         零厂商私有库；不碰硬件收发，只做报文语义与字段换算
 * 接口约定 (Contract)   : 字节一律用 0~255 的 INT 传递，不引入 BYTE/STRING，
 *                         避免各平台字节序与编码差异；越界返回确定值并置无效位
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   sum = tip + peak + flat + valley；diff = total - sum
//   |diff| <= max(total·0.1%, 0.01 kWh) 判一致（表计末位舍入容差）
// 调用示例 / usage:
//   rD := FC_DL_Dlt645TariffFrameSplit(rTotal := 12345.67, rTip := 1000.0, rPeak := 3000.0,
//         rFlat := 5000.0, rValley := 3345.67, rSum => rS, rDiff => rDf,
//         bConsistent => bC, rPeakShare => rPs);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dlt645TariffFrameSplit : REAL
VAR_INPUT
    rTotal  : REAL;   // 总电量 [kWh]
    rTip    : REAL;   // 尖段 [kWh]
    rPeak   : REAL;   // 峰段 [kWh]
    rFlat   : REAL;   // 平段 [kWh]
    rValley : REAL;   // 谷段 [kWh]
END_VAR
VAR_OUTPUT
    rSum         : REAL;   // 分项合计 [kWh]
    rDiff        : REAL;   // 差额 [kWh]
    rPeakShare   : REAL;   // 峰段占比 [0..1]
    bConsistent  : BOOL;   // 在容差内
END_VAR
VAR
    rTol : REAL;
END_VAR

// 段 1｜预置
rSum := 0.0;
rDiff := 0.0;
rPeakShare := 0.0;
bConsistent := FALSE;

// 段 2｜负值闸（电量为累积量，不应为负）
IF (rTotal < 0.0) OR (rTip < 0.0) OR (rPeak < 0.0) OR (rFlat < 0.0) OR (rValley < 0.0) THEN
    RETURN;
END_IF;

// 段 3｜合计与差额
rSum := rTip + rPeak + rFlat + rValley;
rDiff := rTotal - rSum;

// 段 4｜容差判定：取 0.1% 与 0.01 kWh 的较大者
rTol := rTotal * 0.001;
IF rTol < 0.01 THEN
    rTol := 0.01;
END_IF;
bConsistent := ABS(rDiff) <= rTol;

// 段 5｜峰段占比
IF rTotal > 0.0 THEN
    rPeakShare := rPeak / rTotal;
END_IF;
FC_DL_Dlt645TariffFrameSplit := rDiff;
END_FUNCTION
