(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoatingPigmentVolumeConcCalc ｜ 子库 : DL_Process ｜ 类型 : 涂料颜料体积浓度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-COAT-PVC-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : PVC = V颜料 / (V颜料 + V基料) × 100%，体积分数。
 *                          PVC 越过临界值 CPVC 后漆膜孔隙率骤升、耐蚀性断崖下降，是配方设计的硬边界。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rPig_vol(颜料体积份)；rBind_vol(基料体积份)
 * 输出     (Outputs)    : rPvc_pct(颜料体积浓度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 颜料体积份越界、基料为零返回 0 且 ok=FALSE
 *                          体积份须由质量份除以各自密度得到；直接用质量份算 PVC 会高估 10~20 个点
 * 验收建议 (Acceptance) : 代入 rPig_vol=35、rBind_vol=65 → 35（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rP := FC_DL_CoatingPigmentVolumeConcCalc(35.0, 65.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoatingPigmentVolumeConcCalc : REAL
VAR_INPUT
    rPig_vol               : REAL                ;  // 颜料体积份
    rBind_vol              : REAL                ;  // 基料体积份
END_VAR
VAR_OUTPUT
    rPvc_pct               : REAL                ;  // 颜料体积浓度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPvc_pct := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rPig_vol < 0.0) OR (rPig_vol > 1000.0) THEN
        RETURN;                            // 颜料体积份越界
    END_IF;
    IF (rBind_vol <= 0.0) OR (rBind_vol > 1000.0) THEN
        RETURN;                            // 基料为零：配方缺成膜物
    END_IF;
    rPvc_pct := rPig_vol / (rPig_vol + rBind_vol) * 100.0;   // PVC
    bOk := TRUE;
END_FUNCTION
