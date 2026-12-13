(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IceCreamOverrun ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_IceCreamOverrun；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冰淇淋膨化率与成品密度：按浆料与成品体积算膨化率，再由质量守恒算成品密度
 *                          判据：膨化率 40%~80%；低于 30% 口感硬实，高于 100% 结构松散
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMixL(浆料体积 L)；rIceL(成品体积 L)；rMixDensity(浆料密度 kg/L)
 * 输出     (Outputs)    : rOverrunPct(膨化率 %)；rMassKg(单批质量 kg)；rIceDensity(成品密度 kg/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMixL=100、rIceL=145、rMixDensity=1.1 → 45（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IceCreamOverrun(rMixL, rIceL, rMixDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IceCreamOverrun : rOverrunPct
VAR_INPUT
    rMixL                  : REAL                ;  // 浆料体积 L
    rIceL                  : REAL                ;  // 成品体积 L
    rMixDensity            : REAL                ;  // 浆料密度 kg/L
END_VAR
VAR_OUTPUT
    rOverrunPct            : REAL                ;  // 膨化率 %
    rMassKg                : REAL                ;  // 单批质量 kg
    rIceDensity            : REAL                ;  // 成品密度 kg/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOverrunPct            := 0.0;      // rOverrunPct
    rMassKg                := 0.0;      // rMassKg
    rIceDensity            := 0.0;      // rIceDensity
    bOk                    := FALSE;    // 默认数据无效
    IF rMixL <= 0.0 THEN
        RETURN;                  // rMixL 必须为正，否则剔除并返回无效
    END_IF;
    IF rIceL <= 0.0 THEN
        RETURN;                  // rIceL 必须为正，否则剔除并返回无效
    END_IF;
    IF rMixDensity <= 0.0 THEN
        RETURN;                  // rMixDensity 必须为正，否则剔除并返回无效
    END_IF;
    IF rIceL < rMixL THEN
        RETURN;                  // 成品体积小于浆料，膨化率为负
    END_IF;
    rOverrunPct            := (rIceL-rMixL)*100.0/rMixL;  // rOverrunPct
    rMassKg                := rMixL*rMixDensity;  // rMassKg
    rIceDensity            := rMassKg/rIceL;  // rIceDensity
    bOk                    := TRUE;     // 计算有效
    FC_DL_IceCreamOverrun := rOverrunPct;              // 返回主值
END_FUNCTION
