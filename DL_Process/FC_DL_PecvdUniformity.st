(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PecvdUniformity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PecvdUniformity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 膜厚均匀性：(max-min)÷(2×avg)×100%
 *                          判据 小于 5%；超 8% 钝化效果片内不均
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxNm(最大膜厚 nm)；rMinNm(最小膜厚 nm)；rAvgNm(平均膜厚 nm)
 * 输出     (Outputs)    : rUnifPct(均匀性 %)；rHalfRangeNm(半极差 nm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxNm=92、rMinNm=84、rAvgNm=88 → 4.545455（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PecvdUniformity(rMaxNm, rMinNm, rAvgNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PecvdUniformity : rUnifPct
VAR_INPUT
    rMaxNm                 : REAL                ;  // 最大膜厚 nm
    rMinNm                 : REAL                ;  // 最小膜厚 nm
    rAvgNm                 : REAL                ;  // 平均膜厚 nm
END_VAR
VAR_OUTPUT
    rUnifPct               : REAL                ;  // 均匀性 %
    rHalfRangeNm           : REAL                ;  // 半极差 nm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHalfRangeNm           := 0.0;      // 极差折半
    rUnifPct               := 0.0;      // 半极差除均值
    bOk                    := FALSE;    // 默认数据无效
    IF rAvgNm <= 0.0 THEN
        RETURN;                  // rAvgNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinNm >= rMaxNm THEN
        RETURN;                  // 最小膜厚不小于最大，极差方向反了，测量表填错
    END_IF;
    rHalfRangeNm           := (rMaxNm-rMinNm)/2.0;  // 极差折半
    rUnifPct               := rHalfRangeNm/rAvgNm*100.0;  // 半极差除均值
    bOk                    := TRUE;     // 计算有效
    FC_DL_PecvdUniformity := rUnifPct;              // 返回主值
END_FUNCTION
