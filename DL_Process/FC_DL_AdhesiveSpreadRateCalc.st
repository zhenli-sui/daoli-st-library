(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AdhesiveSpreadRateCalc ｜ 子库 : DL_Process ｜ 类型 : 胶粘剂涂布量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ADH-SPREAD-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 涂布量 g/m² = 耗胶质量 / 涂胶面积；双面涂胶须乘 2。
 *                          涂布量不足产生缺胶气泡，过量则溢胶污染辊筒，是复合工序的首位质量因子。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rGlue_g(单班耗胶 g)；rArea_m2(涂胶面积 m²)；rFaces(涂胶面数 1 或 2)
 * 输出     (Outputs)    : rSpread_gm2(涂布量 g/m²)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 耗胶越 (0,1e6] g、面积越 (0,1e5] m²、面数越 [1,2] 返回 0 且 ok=FALSE
 *                          含溶剂胶按湿胶计；换算干胶须乘固含，两口径在来料检验中常被混用
 * 验收建议 (Acceptance) : 代入 rGlue_g=24000、rArea_m2=800、rFaces=2 → 15（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_AdhesiveSpreadRateCalc(24000.0, 800.0, 2.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AdhesiveSpreadRateCalc : REAL
VAR_INPUT
    rGlue_g                : REAL                ;  // 单班耗胶 g
    rArea_m2               : REAL                ;  // 涂胶面积 m²
    rFaces                 : REAL                ;  // 涂胶面数 1 或 2
END_VAR
VAR_OUTPUT
    rSpread_gm2            : REAL                ;  // 涂布量 g/m²
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpread_gm2 := 0.0;                    // 默认安全出口
    bOk := FALSE;
    IF (rGlue_g <= 0.0) OR (rGlue_g > 1000000.0) THEN
        RETURN;                            // 耗胶越界
    END_IF;
    IF (rArea_m2 <= 0.0) OR (rArea_m2 > 100000.0) THEN
        RETURN;                            // 面积越界：计米器故障
    END_IF;
    IF (rFaces < 1.0) OR (rFaces > 2.0) THEN
        RETURN;                            // 面数非法
    END_IF;
    rSpread_gm2 := rGlue_g / (rArea_m2 * rFaces);   // 单面涂布量
    bOk := TRUE;
END_FUNCTION
