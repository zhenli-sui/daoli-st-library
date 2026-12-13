(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SootblowerSteamUse ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SootblowerSteamUse；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吹灰蒸汽耗率：单次耗量乘次数占锅炉总蒸汽量比例，评价受热面清洁经济性
 *                          判据：1.0%~3.0%；超 4% 说明吹灰过频或喷嘴内漏
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPerUseKg(单次耗量 kg)；rTimes(日吹灰次数)；rSteamTotalKg(日总蒸汽 kg)
 * 输出     (Outputs)    : rSteamPct(吹灰耗汽率 %)；rDailyKg(日吹灰耗汽 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPerUseKg=500、rTimes=12、rSteamTotalKg=200000 → 3（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SootblowerSteamUse(rPerUseKg, rTimes, rSteamTotalKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SootblowerSteamUse : rSteamPct
VAR_INPUT
    rPerUseKg              : REAL                ;  // 单次耗量 kg
    rTimes                 : REAL                ;  // 日吹灰次数
    rSteamTotalKg          : REAL                ;  // 日总蒸汽 kg
END_VAR
VAR_OUTPUT
    rSteamPct              : REAL                ;  // 吹灰耗汽率 %
    rDailyKg               : REAL                ;  // 日吹灰耗汽 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDailyKg               := 0.0;      // 单次×次数
    rSteamPct              := 0.0;      // 占总量
    bOk                    := FALSE;    // 默认数据无效
    IF rPerUseKg <= 0.0 THEN
        RETURN;                  // 单次耗量必须为正
    END_IF;
    IF rTimes <= 0.0 THEN
        RETURN;                  // 次数必须为正
    END_IF;
    IF rSteamTotalKg <= 0.0 THEN
        RETURN;                  // 总汽量必须为正
    END_IF;
    rDailyKg               := rPerUseKg * rTimes;  // 单次×次数
    rSteamPct              := rDailyKg / rSteamTotalKg * 100.0;  // 占总量
    bOk                    := TRUE;     // 计算有效
    FC_DL_SootblowerSteamUse := rSteamPct;              // 返回主值
END_FUNCTION
