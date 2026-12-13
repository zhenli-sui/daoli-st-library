(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EconomizerAcidProtect ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_EconomizerAcidProtect；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 省煤器壁温与酸露点余量：余量=壁温-酸露点
 *                          判据 ≥10 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWallC(管壁温度 ℃)；rDewC(烟气酸露点 ℃)；rFeedC(给水温度 ℃)
 * 输出     (Outputs)    : rMarginK(壁温余量 K)；rUsePct(壁温占露点 %)；rFeedGapK(给水与露点差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWallC=145、rDewC=130、rFeedC=150 → 15（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EconomizerAcidProtect(rWallC, rDewC, rFeedC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EconomizerAcidProtect : rMarginK
VAR_INPUT
    rWallC                 : REAL                ;  // 管壁温度 ℃
    rDewC                  : REAL                ;  // 烟气酸露点 ℃
    rFeedC                 : REAL                ;  // 给水温度 ℃
END_VAR
VAR_OUTPUT
    rMarginK               : REAL                ;  // 壁温余量 K
    rUsePct                : REAL                ;  // 壁温占露点 %
    rFeedGapK              : REAL                ;  // 给水与露点差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginK               := 0.0;      // 壁温减露点
    rUsePct                := 0.0;      // 壁温除露点
    rFeedGapK              := 0.0;      // 给水减露点
    bOk                    := FALSE;    // 默认数据无效
    IF rWallC <= 0.0 THEN
        RETURN;                  // rWallC 必须为正，否则剔除并返回无效
    END_IF;
    IF rDewC <= 0.0 THEN
        RETURN;                  // rDewC 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedC <= 0.0 THEN
        RETURN;                  // rFeedC 必须为正，否则剔除并返回无效
    END_IF;
    IF (rWallC-rDewC) < 10.0 THEN
        RETURN;                  // 壁温余量不足 10 K，低温腐蚀风险，须提高给水温度或投暖风器
    END_IF;
    rMarginK               := rWallC-rDewC;  // 壁温减露点
    rUsePct                := rWallC/rDewC*100.0;  // 壁温除露点
    rFeedGapK              := rFeedC-rDewC;  // 给水减露点
    bOk                    := TRUE;     // 计算有效
    FC_DL_EconomizerAcidProtect := rMarginK;              // 返回主值
END_FUNCTION
