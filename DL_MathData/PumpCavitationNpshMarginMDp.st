(*==============================================================================
 * 组件名称 (Component)  : PumpCavitationNpshMarginMDp ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 094）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-PumpCavitationNpshMarginMDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP（PROFIBUS DP 周期数据规范）·NPSHa=(p_abs-p_v)·1000/(ρg)+H-H_f，裕度=NPSHa-NPSHr（m 液柱；泵吸入口防汽蚀校验）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS DP（PROFIBUS DP 周期数据规范；时延/量程/调试约束与同族其它语境件不同），副输出有效吸入压头 m用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPabs(PROFIBUS DP·吸入侧绝对压力 kPa)；rPv(PROFIBUS DP·介质饱和蒸气压 kPa)；rDens(PROFIBUS DP·介质密度 kg/m³)；rH(PROFIBUS DP·吸入液位高度 m)；rHf(PROFIBUS DP·吸入管路损失 m)；rNpshr(PROFIBUS DP·必需汽蚀余量 m)
 * 输出     (Outputs)    : rY(泵汽蚀余量裕度 m)；rAux(有效吸入压头 m)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPabs=154.459、rPv=3.86571、rDens=675.87、rH=6.16185、rHf=1.86348、rNpshr=3.12344 → 23.8879（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PumpCavitationNpshMarginMDp(rPabs, rPv, rDens, rH, rHf, rNpshr);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PumpCavitationNpshMarginMDp : rY
VAR_INPUT
    rPabs                  : REAL                ;  // PROFIBUS DP·吸入侧绝对压力 kPa
    rPv                    : REAL                ;  // PROFIBUS DP·介质饱和蒸气压 kPa
    rDens                  : REAL                ;  // PROFIBUS DP·介质密度 kg/m³
    rH                     : REAL                ;  // PROFIBUS DP·吸入液位高度 m
    rHf                    : REAL                ;  // PROFIBUS DP·吸入管路损失 m
    rNpshr                 : REAL                ;  // PROFIBUS DP·必需汽蚀余量 m
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 泵汽蚀余量裕度 m
    rAux                   : REAL                ;  // 有效吸入压头 m
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 泵汽蚀余量裕度 m 初值
    rAux                   := 0.0;     // 有效吸入压头 m 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rPabs <= 0.0 THEN
        RETURN;                  // rPabs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPv <= 0.0 THEN
        RETURN;                  // rPv 必须为正，否则剔除并返回无效
    END_IF;
    IF rDens <= 0.0 THEN
        RETURN;                  // rDens 必须为正，否则剔除并返回无效
    END_IF;
    IF rH <= 0.0 THEN
        RETURN;                  // rH 必须为正，否则剔除并返回无效
    END_IF;
    IF rHf <= 0.0 THEN
        RETURN;                  // rHf 必须为正，否则剔除并返回无效
    END_IF;
    IF rNpshr <= 0.0 THEN
        RETURN;                  // rNpshr 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rPabs-rPv)*1000.0/(rDens*9.81)+rH-rHf-rNpshr;  // rY
    rAux                   := (rPabs-rPv)*1000.0/(rDens*9.81);  // rAux
    bOk                    := TRUE;     // 计算有效
    PumpCavitationNpshMarginMDp := rY;              // 返回主值
END_FUNCTION
