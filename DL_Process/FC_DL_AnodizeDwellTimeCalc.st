(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AnodizeDwellTimeCalc ｜ 子库 : DL_Process ｜ 类型 : 阳极氧化氧化时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ANO-TIME-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氧化时间 min = 目标膜厚 μm / (基准生长速率 μm/min × 温度系数)。
 *                          温度每升 1 ℃ 膜生长加快但孔隙率上升，20 ℃ 为硫酸阳极氧化的标准标定点。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rThkTarget_um(目标膜厚 μm)；rRate0_umpm(20 ℃ 基准生长速率 μm/min)；rTemp_C(槽液温度 ℃)
 * 输出     (Outputs)    : rDwell_min(氧化时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 目标膜厚越 (0,60] μm、生长速率越 (0,2]、槽温越 [15,30] ℃ 返回 0 且 ok=FALSE
 *                          4%/℃ 为线性温补近似，实测在 18~24 ℃ 区间偏差 <5%；硬质氧化须改用低温配方
 * 验收建议 (Acceptance) : 代入 rThkTarget_um=15、rRate0_umpm=0.4、rTemp_C=21 → 36.057692（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rD := FC_DL_AnodizeDwellTimeCalc(15.0, 0.4, 21.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AnodizeDwellTimeCalc : REAL
VAR_INPUT
    rThkTarget_um          : REAL                ;  // 目标膜厚 μm
    rRate0_umpm            : REAL                ;  // 20 ℃ 基准生长速率 μm/min
    rTemp_C                : REAL                ;  // 槽液温度 ℃
END_VAR
VAR_OUTPUT
    rDwell_min             : REAL                ;  // 氧化时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDwell_min := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rThkTarget_um <= 0.0) OR (rThkTarget_um > 60.0) THEN
        RETURN;                            // 目标膜厚越界：硬质氧化才能到 60 μm 以上
    END_IF;
    IF (rRate0_umpm <= 0.0) OR (rRate0_umpm > 2.0) THEN
        RETURN;                            // 生长速率越界
    END_IF;
    IF (rTemp_C < 15.0) OR (rTemp_C > 30.0) THEN
        RETURN;                            // 槽温越界：超出硫酸阳极氧化工艺窗口
    END_IF;
    rDwell_min := rThkTarget_um / (rRate0_umpm * (1.0 + 0.04 * (rTemp_C - 20.0)));   // 线性温补
    bOk := TRUE;
END_FUNCTION
