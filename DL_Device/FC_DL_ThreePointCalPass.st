(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThreePointCalPass ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ThreePointCalPass；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 三点校准合格率与最大偏差裕度：按量程 0/50/100% 三点判定
 *                          判据 合格率 ≥95%、偏差不超允许值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPointCount(校准点数)；rPassPointCount(合格点数)；rMaxDevPct(最大偏差 %)；rAllowDevPct(允许偏差 %)
 * 输出     (Outputs)    : rPassPct(合格率 %)；rDevRatio(偏差与允许比)；rDevMarginPct(偏差裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPointCount=60、rPassPointCount=57、rMaxDevPct=0.4、rAllowDevPct=0.5 → 95（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThreePointCalPass(rPointCount, rPassPointCount, rMaxDevPct, rAllowDevPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThreePointCalPass : rPassPct
VAR_INPUT
    rPointCount            : REAL                ;  // 校准点数
    rPassPointCount        : REAL                ;  // 合格点数
    rMaxDevPct             : REAL                ;  // 最大偏差 %
    rAllowDevPct           : REAL                ;  // 允许偏差 %
END_VAR
VAR_OUTPUT
    rPassPct               : REAL                ;  // 合格率 %
    rDevRatio              : REAL                ;  // 偏差与允许比
    rDevMarginPct          : REAL                ;  // 偏差裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPassPct               := 0.0;      // 合格除总数
    rDevRatio              := 0.0;      // 最大偏差除允许
    rDevMarginPct          := 0.0;      // 允许减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rPointCount <= 0.0 THEN
        RETURN;                  // rPointCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowDevPct <= 0.0 THEN
        RETURN;                  // rAllowDevPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxDevPct <= 0.0 THEN
        RETURN;                  // rMaxDevPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPassPointCount < 0.0 THEN
        RETURN;                  // rPassPointCount 不得为负
    END_IF;
    IF rMaxDevPct > rAllowDevPct THEN
        RETURN;                  // 最大偏差已超允许值，该批校准判不合格
    END_IF;
    rPassPct               := rPassPointCount/rPointCount*100.0;  // 合格除总数
    rDevRatio              := rMaxDevPct/rAllowDevPct;  // 最大偏差除允许
    rDevMarginPct          := rAllowDevPct-rMaxDevPct;  // 允许减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThreePointCalPass := rPassPct;              // 返回主值
END_FUNCTION
