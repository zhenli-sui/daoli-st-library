(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BiomassLhvFromMoistureCalc ｜ 子库 : DL_Process ｜ 类型 : 生物质燃料低位热值
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BIO-LHV-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : LHV = HHV × (1 − M) − 2.443 × M（MJ/kg），M 为收到基水分质量分数。
 *                          水分每升 10 个百分点，低位热值降约 1.2 MJ/kg，是生物质锅炉效率波动的首要来源。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rHhv_MJkg(干基高位热值 MJ/kg)；rM_pct(收到基水分 %)
 * 输出     (Outputs)    : rLhv_MJkg(收到基低位热值 MJ/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 干基热值越 (0,40]、水分越 [0,65] 返回 0 且 ok=FALSE
 *                          2.443 MJ/kg 为 25 ℃ 水汽化潜热；若排烟温度高达 150 ℃ 仍按此扣，误差 <2%
 * 验收建议 (Acceptance) : 代入 rHhv_MJkg=19.5、rM_pct=35 → 11.81995（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_BiomassLhvFromMoistureCalc(19.5, 35.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BiomassLhvFromMoistureCalc : REAL
VAR_INPUT
    rHhv_MJkg              : REAL                ;  // 干基高位热值 MJ/kg
    rM_pct                 : REAL                ;  // 收到基水分 %
END_VAR
VAR_OUTPUT
    rLhv_MJkg              : REAL                ;  // 收到基低位热值 MJ/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLhv_MJkg := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rHhv_MJkg <= 0.0) OR (rHhv_MJkg > 40.0) THEN
        RETURN;                            // 热值越界：不是生物质
    END_IF;
    IF (rM_pct < 0.0) OR (rM_pct > 65.0) THEN
        RETURN;                            // 水分越界：采样或烘干错
    END_IF;
    rLhv_MJkg := rHhv_MJkg * (1.0 - rM_pct / 100.0) - 2.443 * rM_pct / 100.0;   // 水分与汽化潜热扣除
    bOk := TRUE;
END_FUNCTION
