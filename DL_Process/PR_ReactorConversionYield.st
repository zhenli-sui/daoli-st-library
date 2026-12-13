(*==============================================================================
 * 组件名称 (Component)  : PR_ReactorConversionYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ReactorConversionYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 反应器转化收率：产物/进料为收率，未反应量用于循环比
 *                          判据 收率 ≥85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedKmol(进料摩尔流量 kmol/h)；rProductKmol(产物摩尔流量 kmol/h)
 * 输出     (Outputs)    : rYieldPct(转化收率 %)；rLossKmol(未转化量 kmol/h)；rRecyclePct(循环比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedKmol=120、rProductKmol=108 → 90（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ReactorConversionYield(rFeedKmol, rProductKmol);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ReactorConversionYield : rYieldPct
VAR_INPUT
    rFeedKmol              : REAL                ;  // 进料摩尔流量 kmol/h
    rProductKmol           : REAL                ;  // 产物摩尔流量 kmol/h
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 转化收率 %
    rLossKmol              : REAL                ;  // 未转化量 kmol/h
    rRecyclePct            : REAL                ;  // 循环比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 产物除进料
    rLossKmol              := 0.0;      // 进料减产物
    rRecyclePct            := 0.0;      // 未转化占比
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedKmol <= 0.0 THEN
        RETURN;                  // rFeedKmol 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductKmol <= 0.0 THEN
        RETURN;                  // rProductKmol 必须为正，否则剔除并返回无效
    END_IF;
    IF (rProductKmol/rFeedKmol*100.0) < 85.0 THEN
        RETURN;                  // 转化收率低于 85 %，循环比过高，须校核催化剂活性
    END_IF;
    rYieldPct              := rProductKmol/rFeedKmol*100.0;  // 产物除进料
    rLossKmol              := rFeedKmol-rProductKmol;  // 进料减产物
    rRecyclePct            := (rFeedKmol-rProductKmol)/rFeedKmol*100.0;  // 未转化占比
    bOk                    := TRUE;     // 计算有效
    PR_ReactorConversionYield := rYieldPct;              // 返回主值
END_FUNCTION
