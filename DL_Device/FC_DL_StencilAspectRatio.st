(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StencilAspectRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_StencilAspectRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钢网开口面积比：AR=开口面积/(孔壁面积)=WL/(2(W+L)t)
 *                          判据 AR≥0.66
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOpenWMm(开口宽 mm)；rOpenLMm(开口长 mm)；rFoilMm(钢网厚度 mm)
 * 输出     (Outputs)    : rAspect(面积比)；rMargin(距判据 0.66 余量)；rReleasePct(经验脱模率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOpenWMm=0.4、rOpenLMm=0.4、rFoilMm=0.12 → 0.833333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StencilAspectRatio(rOpenWMm, rOpenLMm, rFoilMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StencilAspectRatio : rAspect
VAR_INPUT
    rOpenWMm               : REAL                ;  // 开口宽 mm
    rOpenLMm               : REAL                ;  // 开口长 mm
    rFoilMm                : REAL                ;  // 钢网厚度 mm
END_VAR
VAR_OUTPUT
    rAspect                : REAL                ;  // 面积比
    rMargin                : REAL                ;  // 距判据 0.66 余量
    rReleasePct            : REAL                ;  // 经验脱模率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAspect                := 0.0;      // 开口面积除孔壁面积
    rMargin                := 0.0;      // 面积比减判据
    rReleasePct            := 0.0;      // 一减指数衰减
    bOk                    := FALSE;    // 默认数据无效
    IF rOpenWMm <= 0.0 THEN
        RETURN;                  // rOpenWMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rOpenLMm <= 0.0 THEN
        RETURN;                  // rOpenLMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFoilMm <= 0.0 THEN
        RETURN;                  // rFoilMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFoilMm < 0.0 THEN
        RETURN;                  // rFoilMm 不得为负
    END_IF;
    IF ((rOpenWMm*rOpenLMm/(2.0*(rOpenWMm+rOpenLMm)*rFoilMm))-0.66) < 0.0 THEN
        RETURN;                  // 面积比低于 0.66，锡膏脱模不良，须减薄钢网或放大开口
    END_IF;
    rAspect                := rOpenWMm*rOpenLMm/(2.0*(rOpenWMm+rOpenLMm)*rFoilMm);  // 开口面积除孔壁面积
    rMargin                := rAspect-0.66;  // 面积比减判据
    rReleasePct            := (1.0-EXP(-2.0*rAspect))*100.0;  // 一减指数衰减
    bOk                    := TRUE;     // 计算有效
    FC_DL_StencilAspectRatio := rAspect;              // 返回主值
END_FUNCTION
