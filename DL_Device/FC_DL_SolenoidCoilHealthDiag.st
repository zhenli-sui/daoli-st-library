(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SolenoidCoilHealthDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   电磁阀线圈健康度：由电压电流求阻值、按铜温系数折算到 25 °C，与铭牌阻值比对判短路/开路。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；仅适用于直流线圈（AC 线圈含感抗，阻值法不适用）；R25 偏差 ±10% 为关注带
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rVoltV         : REAL                     ｜ 线圈电压（V DC）
// [IN  ] rAmpA          : REAL                     ｜ 线圈电流（A）
// [IN  ] rTempC         : REAL                     ｜ 线圈温度（°C）
// [IN  ] rR0Ohm         : REAL                     ｜ 铭牌 25 °C 阻值（Ω）
// [OUT ] rRohm          : REAL                     ｜ 实测阻值（Ω）
// [OUT ] rR25Ohm        : REAL                     ｜ 折算 25 °C 阻值（Ω）
// [OUT ] rDevPct        : REAL                     ｜ 对铭牌偏差（%）
// [OUT ] nState         : INT                      ｜ 0 正常 1 开路 2 短路
// [LOC ] rR             : REAL                     ｜ 阻值
// [LOC ] rDen           : REAL                     ｜ 温度系数项
// [LOC ] rDev           : REAL                     ｜ 偏差
// 计算口径 / formula:
//   R=U/I；R25=R/(1+α(T-25))；dev=(R25-R0)/R0*100；|dev|>10 判异常，R25≥3R0 开路
// 调用示例 / usage:
//   r := FC_DL_SolenoidCoilHealthDiag(rVoltV := 24.0, rAmpA := 0.32, rTempC := 60.0,
//                rR0Ohm := 66.0, rRohm => {'rVoltV': 24.0, 'rAmpA': 0.32, 'rTempC': 60.0, 'rR0Ohm': 66.0}, rR25Ohm => 65.9312,
//                rDevPct => -0.1043, nState => 0);
//   // 75 Ω @60 °C 折算 65.9 Ω，偏离铭牌 −0.1% → 正常 → rRohm={'rVoltV': 24.0, 'rAmpA': 0.32, 'rTempC': 60.0, 'rR0Ohm': 66.0}；rR25Ohm=65.9312；rDevPct=-0.1043；nState=0
// 扫描周期 / scan:  每次得电时测一次（通电 50 ms 后采样，避开涌流）；温度用线圈内置 PT100 或热模型
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SolenoidCoilHealthDiag : BOOL
VAR_INPUT
    rVoltV         : REAL                      ;  // 线圈电压（V DC） / 
    rAmpA          : REAL                      ;  // 线圈电流（A） / 
    rTempC         : REAL                      ;  // 线圈温度（°C） / 
    rR0Ohm         : REAL                      ;  // 铭牌 25 °C 阻值（Ω） / 
END_VAR
VAR_OUTPUT
    rRohm          : REAL                      ;  // 实测阻值（Ω） / 
    rR25Ohm        : REAL                      ;  // 折算 25 °C 阻值（Ω） / 
    rDevPct        : REAL                      ;  // 对铭牌偏差（%） / 
    nState         : INT                       ;  // 0 正常 1 开路 2 短路 / 
END_VAR
VAR
    rR             : REAL                      ;  // 阻值 / 
    rDen           : REAL                      ;  // 温度系数项 / 
    rDev           : REAL                      ;  // 偏差 / 
END_VAR
VAR CONSTANT
    ALPHA_CU                  : REAL     := 0.00393          ;  // 铜温度系数 1/K / cu alpha
    AMP_MIN                   : REAL     := 0.001            ;  // 电流下限防除零 / min amp
    DEV_LIM                   : REAL     := 10.0             ;  // 允许偏差 % / dev limit
END_VAR
IF rAmpA < AMP_MIN THEN
    rRohm := 0.0;
    rR25Ohm := 0.0;
    rDevPct := 0.0;
    nState := 1;
    RETURN;
END_IF;
rR := rVoltV / rAmpA;
rRohm := rR;
rDen := 1.0 + ALPHA_CU * (rTempC - 25.0);
IF rDen < 0.1 THEN
    rDen := 0.1;
END_IF;
rR25Ohm := rR / rDen;
IF rR0Ohm > 0.001 THEN
    rDev := 100.0 * (rR25Ohm - rR0Ohm) / rR0Ohm;
ELSE
    rDev := 0.0;
END_IF;
rDevPct := rDev;
IF rR25Ohm >= 3.0 * rR0Ohm THEN
    nState := 1;
ELSIF ABS(rDev) > DEV_LIM THEN
    IF rDev < 0.0 THEN
        nState := 2;
    ELSE
        nState := 1;
    END_IF;
ELSE
    nState := 0;
END_IF;
END_FUNCTION
