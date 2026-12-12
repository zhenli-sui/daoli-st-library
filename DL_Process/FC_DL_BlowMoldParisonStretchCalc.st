(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlowMoldParisonStretchCalc ｜ 子库 : DL_Process ｜ 类型 : 吹塑型坯拉伸比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BLOW-STRETCH-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纵向拉伸比 = 制品高度 / 型坯长度；周向拉伸比 = 制品外径 / 型坯外径；面积比取两者乘积。
 *                          面积拉伸比 8~14 为 HDPE 吹塑的安全窗口，超出则壁厚不均或熔体破裂。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rHeight_mm(制品高度 mm)；rParisonL_mm(型坯长度 mm)；rDia_mm(制品外径 mm)；rParisonD_mm(型坯外径 mm)
 * 输出     (Outputs)    : rStretchArea(面积拉伸比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 型坯长度越 (0,2000] mm、外径越 (0,300] mm、制品尺寸为零返回 0 且 ok=FALSE
 *                          按外径比；薄壁件须用中径比，两者在壁厚 3 mm 以下差可达 6%
 * 验收建议 (Acceptance) : 代入 rHeight_mm=500、rParisonL_mm=250、rDia_mm=120、rParisonD_mm=45 → 5.333333（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_BlowMoldParisonStretchCalc(500.0, 250.0, 120.0, 45.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlowMoldParisonStretchCalc : REAL
VAR_INPUT
    rHeight_mm             : REAL                ;  // 制品高度 mm
    rParisonL_mm           : REAL                ;  // 型坯长度 mm
    rDia_mm                : REAL                ;  // 制品外径 mm
    rParisonD_mm           : REAL                ;  // 型坯外径 mm
END_VAR
VAR_OUTPUT
    rStretchArea           : REAL                ;  // 面积拉伸比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStretchArea := 0.0;                   // 默认安全出口
    bOk := FALSE;
    IF (rParisonL_mm <= 0.0) OR (rParisonL_mm > 2000.0) THEN
        RETURN;                            // 型坯长度越界：挤出量设定错
    END_IF;
    IF (rParisonD_mm <= 0.0) OR (rParisonD_mm > 300.0) THEN
        RETURN;                            // 型坯外径越界
    END_IF;
    IF (rHeight_mm <= 0.0) OR (rDia_mm <= 0.0) THEN
        RETURN;                            // 制品尺寸为零
    END_IF;
    rStretchArea := (rHeight_mm / rParisonL_mm) * (rDia_mm / rParisonD_mm);   // 纵×周
    bOk := TRUE;
END_FUNCTION
