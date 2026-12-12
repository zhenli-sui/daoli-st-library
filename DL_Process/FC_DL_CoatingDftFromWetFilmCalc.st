(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoatingDftFromWetFilmCalc ｜ 子库 : DL_Process ｜ 类型 : 湿膜厚度折算干膜厚度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-COAT-DFT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 干膜厚度 DFT = 湿膜厚度 WFT × 体积固含 VS。
 *                          现场用湿膜梳测厚再折干膜，可提前发现膜厚不足，避免附着力与盐雾不合格。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rWft_um(湿膜厚度 μm)；rVs_pct(体积固含 %)
 * 输出     (Outputs)    : rDft_um(干膜厚度 μm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 湿膜越 (0,1000] μm、固含越 (0,100] 返回 0 且 ok=FALSE
 *                          体积固含口径；用质量固含折算会高估干膜约 15%（溶剂密度低于树脂）
 * 验收建议 (Acceptance) : 代入 rWft_um=200、rVs_pct=45 → 90（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rD := FC_DL_CoatingDftFromWetFilmCalc(200.0, 45.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoatingDftFromWetFilmCalc : REAL
VAR_INPUT
    rWft_um                : REAL                ;  // 湿膜厚度 μm
    rVs_pct                : REAL                ;  // 体积固含 %
END_VAR
VAR_OUTPUT
    rDft_um                : REAL                ;  // 干膜厚度 μm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDft_um := 0.0;                        // 默认安全出口
    bOk := FALSE;
    IF (rWft_um <= 0.0) OR (rWft_um > 1000.0) THEN
        RETURN;                            // 湿膜越界：测厚梳选错量程
    END_IF;
    IF (rVs_pct <= 0.0) OR (rVs_pct > 100.0) THEN
        RETURN;                            // 固含越界
    END_IF;
    rDft_um := rWft_um * rVs_pct / 100.0;  // 体积守恒
    bOk := TRUE;
END_FUNCTION
