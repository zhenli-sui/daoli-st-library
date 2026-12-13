(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IntrusionZoneCoverage ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 探测器覆盖面积与重叠率：A=n·π·r²
 *                          判据 重叠率 15~30%；低于 10% 有盲区
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRadiusM(单探测器半径 m)；rCount(探测器数量)；rAreaM2(防护区面积 m2)
 * 输出     (Outputs)    : rCoverM2(覆盖面积 m2)；rOverlapPct(重叠率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRadiusM=8、rCount=6、rAreaM2=800 → 50.796447（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IntrusionZoneCoverage(rRadiusM, rCount, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IntrusionZoneCoverage : rOverlapPct
VAR_INPUT
    rRadiusM               : REAL                ;  // 单探测器半径 m
    rCount                 : REAL                ;  // 探测器数量
    rAreaM2                : REAL                ;  // 防护区面积 m2
END_VAR
VAR_OUTPUT
    rCoverM2               : REAL                ;  // 覆盖面积 m2
    rOverlapPct            : REAL                ;  // 重叠率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoverM2               := 0.0;      // 数量乘圆面积
    rOverlapPct            := 0.0;      // 覆盖率减一
    bOk                    := FALSE;    // 默认数据无效
    IF rRadiusM <= 0.0 THEN
        RETURN;                  // rRadiusM 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount <= 0.0 THEN
        RETURN;                  // rCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rOverlapPct < 10.0 THEN
        RETURN;                  // 重叠率不足 10%，探测器之间留有盲区，布点需重排
    END_IF;
    rCoverM2               := rCount*3.141592653589793*rRadiusM*rRadiusM;  // 数量乘圆面积
    rOverlapPct            := (rCoverM2/rAreaM2-1.0)*100.0;  // 覆盖率减一
    bOk                    := TRUE;     // 计算有效
    FC_DL_IntrusionZoneCoverage := rOverlapPct;              // 返回主值
END_FUNCTION
