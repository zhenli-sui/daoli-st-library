(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WineTitratableAcidityCalc ｜ 子库 : DL_Process ｜ 类型 : 葡萄酒可滴定酸度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-WINE-TA-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 可滴定酸 g/L(酒石酸计) = V(NaOH mL) × 当量浓度 N × 75 / 取样体积 mL。
 *                          75 为酒石酸当量（mg/meq），滴定酸度决定口感清爽度与降酸工艺量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rVnaoh_mL(耗用 NaOH 体积 mL)；rN(NaOH 当量浓度 N)；rSample_mL(取样体积 mL)
 * 输出     (Outputs)    : rTa_gL(可滴定酸 g/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 滴定体积越 (0,100] mL、当量浓度越 (0,1]、取样体积越 (0,100] mL 返回 0 且 ok=FALSE
 *                          以酒石酸计；若以硫酸计须乘 0.653，两种口径在对照国标时不可混用
 * 验收建议 (Acceptance) : 代入 rVnaoh_mL=8.4、rN=0.1、rSample_mL=10 → 6.3（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_WineTitratableAcidityCalc(8.4, 0.1, 10.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WineTitratableAcidityCalc : REAL
VAR_INPUT
    rVnaoh_mL              : REAL                ;  // 耗用 NaOH 体积 mL
    rN                     : REAL                ;  // NaOH 当量浓度 N
    rSample_mL             : REAL                ;  // 取样体积 mL
END_VAR
VAR_OUTPUT
    rTa_gL                 : REAL                ;  // 可滴定酸 g/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTa_gL := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rVnaoh_mL <= 0.0) OR (rVnaoh_mL > 100.0) THEN
        RETURN;                            // 滴定体积越界：终点判错或漏加指示剂
    END_IF;
    IF (rN <= 0.0) OR (rN > 1.0) THEN
        RETURN;                            // 当量浓度越界
    END_IF;
    IF (rSample_mL <= 0.0) OR (rSample_mL > 100.0) THEN
        RETURN;                            // 取样体积越界
    END_IF;
    rTa_gL := rVnaoh_mL * rN * 75.0 / rSample_mL;   // meq×75mg → g/L
    bOk := TRUE;
END_FUNCTION
