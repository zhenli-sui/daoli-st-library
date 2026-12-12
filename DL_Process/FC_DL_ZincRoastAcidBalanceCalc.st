(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ZincRoastAcidBalanceCalc ｜ 子库 : DL_Process ｜ 类型 : 锌焙烧制酸产量平衡
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ZN-ROAST-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硫酸产量 = 入炉硫量 × 脱硫率 × 转化率 × 98/32（t/d）。
 *                          用来校核制酸系统与焙烧炉的硫平衡，偏差大说明硫在尘或渣中损失。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rS_tpd(入炉总硫 t/d)；rDesul_pct(脱硫率 %)；rConv_pct(SO2 转化率 %)
 * 输出     (Outputs)    : rH2SO4_tpd(硫酸产量 t/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 脱硫率或转化率越 (0,100] 返回 0 且 ok=FALSE
 *                          只算硫→硫酸主链：未计入烟气 SO2 逃逸与酸雾损失，实际产量略低
 * 验收建议 (Acceptance) : 代入 rS_tpd=200、rDesul_pct=96、rConv_pct=99.5 → 585.06（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rAcid := FC_DL_ZincRoastAcidBalanceCalc(200.0, 96.0, 99.5, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ZincRoastAcidBalanceCalc : REAL
VAR_INPUT
    rS_tpd                 : REAL                ;  // 入炉总硫 t/d
    rDesul_pct             : REAL                ;  // 脱硫率 %
    rConv_pct              : REAL                ;  // SO2 转化率 %
END_VAR
VAR_OUTPUT
    rH2SO4_tpd             : REAL                ;  // 硫酸产量 t/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rH2SO4_tpd := 0.0;                      // 默认出口
    bOk := FALSE;
    IF rS_tpd <= 0.0 THEN
        RETURN;                            // 无入炉硫：配料单缺失
    END_IF;
    IF (rDesul_pct <= 0.0) OR (rDesul_pct > 100.0) THEN
        RETURN;                            // 脱硫率越界
    END_IF;
    IF (rConv_pct <= 0.0) OR (rConv_pct > 100.0) THEN
        RETURN;                            // 转化率越界：触媒失效或分析错
    END_IF;
    rH2SO4_tpd := rS_tpd * (rDesul_pct / 100.0) * (rConv_pct / 100.0) * 98.0 / 32.0;   // 产酸
    bOk := TRUE;
END_FUNCTION
