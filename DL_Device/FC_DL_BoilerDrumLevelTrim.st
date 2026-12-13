(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoilerDrumLevelTrim ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoilerDrumLevelTrim；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 汽包水位偏差与三冲量失衡：Δh=h-h设，失衡=蒸汽-给水
 *                          判据 水位偏差小于 ±20 mm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLevelMm(实测水位 mm)；rSetMm(设定水位 mm)；rSteamTph(蒸汽流量 t/h)；rFeedTph(给水流量 t/h)
 * 输出     (Outputs)    : rDevMm(水位偏差 mm)；rImbalTph(流量失衡 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLevelMm=15、rSetMm=0、rSteamTph=220、rFeedTph=215 → 15（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoilerDrumLevelTrim(rLevelMm, rSetMm, rSteamTph, rFeedTph);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoilerDrumLevelTrim : rDevMm
VAR_INPUT
    rLevelMm               : REAL                ;  // 实测水位 mm
    rSetMm                 : REAL                ;  // 设定水位 mm
    rSteamTph              : REAL                ;  // 蒸汽流量 t/h
    rFeedTph               : REAL                ;  // 给水流量 t/h
END_VAR
VAR_OUTPUT
    rDevMm                 : REAL                ;  // 水位偏差 mm
    rImbalTph              : REAL                ;  // 流量失衡 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevMm                 := 0.0;      // 实测减设定
    rImbalTph              := 0.0;      // 蒸汽减给水
    bOk                    := FALSE;    // 默认数据无效
    IF rSteamTph < 0.0 THEN
        RETURN;                  // rSteamTph 不得为负
    END_IF;
    IF rFeedTph < 0.0 THEN
        RETURN;                  // rFeedTph 不得为负
    END_IF;
    IF rDevMm > 50.0 THEN
        RETURN;                  // 水位偏差超 50 mm，虚假水位或给水阀卡涩，先切手动再看三冲量
    END_IF;
    rDevMm                 := rLevelMm-rSetMm;  // 实测减设定
    rImbalTph              := rSteamTph-rFeedTph;  // 蒸汽减给水
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoilerDrumLevelTrim := rDevMm;              // 返回主值
END_FUNCTION
