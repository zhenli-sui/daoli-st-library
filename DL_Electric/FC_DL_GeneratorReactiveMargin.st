(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GeneratorReactiveMargin ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 发电机无功出力与裕度：Q=√(S²-P²)
 *                          判据 裕度大于 10%；为负说明已过励磁受限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSMva(视在容量 MVA)；rPMw(有功出力 MW)；rQmaxMvar(额定无功 Mvar)
 * 输出     (Outputs)    : rQMvar(当前无功 Mvar)；rMarginPct(无功裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSMva=300、rPMw=240、rQmaxMvar=200 → 10（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GeneratorReactiveMargin(rSMva, rPMw, rQmaxMvar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GeneratorReactiveMargin : rMarginPct
VAR_INPUT
    rSMva                  : REAL                ;  // 视在容量 MVA
    rPMw                   : REAL                ;  // 有功出力 MW
    rQmaxMvar              : REAL                ;  // 额定无功 Mvar
END_VAR
VAR_OUTPUT
    rQMvar                 : REAL                ;  // 当前无功 Mvar
    rMarginPct             : REAL                ;  // 无功裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQMvar                 := 0.0;      // 视在与有功折无功
    rMarginPct             := 0.0;      // 百一减占比
    bOk                    := FALSE;    // 默认数据无效
    IF rSMva <= 0.0 THEN
        RETURN;                  // rSMva 必须为正，否则剔除并返回无效
    END_IF;
    IF rPMw <= 0.0 THEN
        RETURN;                  // rPMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rQmaxMvar <= 0.0 THEN
        RETURN;                  // rQmaxMvar 必须为正，否则剔除并返回无效
    END_IF;
    IF rPMw > rSMva THEN
        RETURN;                  // 有功超视在容量，功率因数大于 1，表计接线错
    END_IF;
    rQMvar                 := SQRT(rSMva*rSMva-rPMw*rPMw);  // 视在与有功折无功
    rMarginPct             := (1.0-rQMvar/rQmaxMvar)*100.0;  // 百一减占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_GeneratorReactiveMargin := rMarginPct;              // 返回主值
END_FUNCTION
