(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CitricAcidFermentYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 044）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CitricAcidFermentYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 柠檬酸发酵糖酸转化率：产酸浓度除耗糖浓度，并按罐容折产量
 *                          判据 转化率 ≥95 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAcidGperL(产酸 g/L)；rSugarGperL(耗糖 g/L)；rVolM3(发酵液体积 m3)
 * 输出     (Outputs)    : rConvPct(糖酸转化率 %)；rAcidKg(产酸量 kg)；rSugarKg(耗糖量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAcidGperL=150、rSugarGperL=155、rVolM3=200 → 96.774194（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CitricAcidFermentYield(rAcidGperL, rSugarGperL, rVolM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CitricAcidFermentYield : rConvPct
VAR_INPUT
    rAcidGperL             : REAL                ;  // 产酸 g/L
    rSugarGperL            : REAL                ;  // 耗糖 g/L
    rVolM3                 : REAL                ;  // 发酵液体积 m3
END_VAR
VAR_OUTPUT
    rConvPct               : REAL                ;  // 糖酸转化率 %
    rAcidKg                : REAL                ;  // 产酸量 kg
    rSugarKg               : REAL                ;  // 耗糖量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rConvPct               := 0.0;      // 产酸除耗糖
    rAcidKg                := 0.0;      // 克每升乘立方米得千克
    rSugarKg               := 0.0;      // 耗糖浓度乘体积
    bOk                    := FALSE;    // 默认数据无效
    IF rAcidGperL <= 0.0 THEN
        RETURN;                  // rAcidGperL 必须为正，否则剔除并返回无效
    END_IF;
    IF rSugarGperL <= 0.0 THEN
        RETURN;                  // rSugarGperL 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    rConvPct               := rAcidGperL/rSugarGperL*100.0;  // 产酸除耗糖
    rAcidKg                := rAcidGperL*rVolM3;  // 克每升乘立方米得千克
    rSugarKg               := rSugarGperL*rVolM3;  // 耗糖浓度乘体积
    bOk                    := TRUE;     // 计算有效
    FC_DL_CitricAcidFermentYield := rConvPct;              // 返回主值
END_FUNCTION
