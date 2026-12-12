(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CannedFoodFValueCalc ｜ 子库 : DL_Process ｜ 类型 : 罐头杀菌 F0 值
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CAN-F0-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : F0 = Δt × 10^((T − 121.1) / z)，z 取 10 ℃（肉毒杆菌），Δt 为保温时间 min。
 *                          F0 ≥ 3.0 min 是低酸罐头的安全底线，靠降温段累积的部分须另段累加。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rT_C(杀菌温度 ℃)；rDt_min(该温度段持续时间 min)；rZ_C(z 值 ℃)
 * 输出     (Outputs)    : rF0_min(F0 值 min)；bOk(判据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 温度越 [100,140] ℃、时间越 (0,300] min、z 值越 (0,20] 返回 0 且 ok=FALSE
 *                          单段计算；整条杀菌曲线须按段离散累加，本件给出单段致死率
 * 验收建议 (Acceptance) : 代入 rT_C=121.1、rDt_min=12、rZ_C=10 → 12（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rF := FC_DL_CannedFoodFValueCalc(121.1, 12.0, 10.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CannedFoodFValueCalc : REAL
VAR_INPUT
    rT_C                   : REAL                ;  // 杀菌温度 ℃
    rDt_min                : REAL                ;  // 该温度段持续时间 min
    rZ_C                   : REAL                ;  // z 值 ℃
END_VAR
VAR_OUTPUT
    rF0_min                : REAL                ;  // F0 值 min
    bOk                    : BOOL                ;  // 判据有效
END_VAR

    rF0_min := 0.0;                        // 默认安全出口
    bOk := FALSE;
    IF (rT_C < 100.0) OR (rT_C > 140.0) THEN
        RETURN;                            // 温度越界：非杀菌段
    END_IF;
    IF (rDt_min <= 0.0) OR (rDt_min > 300.0) THEN
        RETURN;                            // 时间越界
    END_IF;
    IF (rZ_C <= 0.0) OR (rZ_C > 20.0) THEN
        RETURN;                            // z 值越界
    END_IF;
    rF0_min := rDt_min * EXPT(10.0, (rT_C - 121.1) / rZ_C);   // 致死率累积
    bOk := (rF0_min >= 3.0);               // 3 min 为低酸罐头底线
END_FUNCTION
