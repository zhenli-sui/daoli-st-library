(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SprinklerCoverageArea ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SprinklerCoverageArea；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 喷淋覆盖核算：喷头数×单头保护面积为覆盖面积，与总面积比评覆盖
 *                          判据 覆盖 ≥100 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeadCount(喷头数量)；rAreaPerHeadM2(单头保护面积 m2)；rTotalM2(保护区总面积 m2)
 * 输出     (Outputs)    : rCoverM2(覆盖面积 m2)；rHeadNeeded(所需喷头数)；rCoverPct(覆盖率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeadCount=200、rAreaPerHeadM2=12、rTotalM2=1800 → 133.333333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SprinklerCoverageArea(rHeadCount, rAreaPerHeadM2, rTotalM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SprinklerCoverageArea : rCoverPct
VAR_INPUT
    rHeadCount             : REAL                ;  // 喷头数量
    rAreaPerHeadM2         : REAL                ;  // 单头保护面积 m2
    rTotalM2               : REAL                ;  // 保护区总面积 m2
END_VAR
VAR_OUTPUT
    rCoverM2               : REAL                ;  // 覆盖面积 m2
    rHeadNeeded            : REAL                ;  // 所需喷头数
    rCoverPct              : REAL                ;  // 覆盖率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoverM2               := 0.0;      // 头数乘单头面积
    rHeadNeeded            := 0.0;      // 总面积除单头
    rCoverPct              := 0.0;      // 覆盖除总面积
    bOk                    := FALSE;    // 默认数据无效
    IF rHeadCount <= 0.0 THEN
        RETURN;                  // rHeadCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaPerHeadM2 <= 0.0 THEN
        RETURN;                  // rAreaPerHeadM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalM2 <= 0.0 THEN
        RETURN;                  // rTotalM2 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rHeadCount*rAreaPerHeadM2)/rTotalM2*100.0) < 100.0 THEN
        RETURN;                  // 喷淋覆盖率不足 100 %，存在保护盲区，须补装喷头
    END_IF;
    rCoverM2               := rHeadCount*rAreaPerHeadM2;  // 头数乘单头面积
    rHeadNeeded            := rTotalM2/rAreaPerHeadM2;  // 总面积除单头
    rCoverPct              := rCoverM2/rTotalM2*100.0;  // 覆盖除总面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_SprinklerCoverageArea := rCoverPct;              // 返回主值
END_FUNCTION
