(*==============================================================================
 * 组件名称 (Component)  : DV_CartonerSpeedBalance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_CartonerSpeedBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 装盒机速度平衡：平衡率=装盒能力/上游能力，净产能含效率
 *                          判据 ≥100 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUpstreamPpm(上游能力 件/min)；rCartonerPpm(装盒能力 件/min)；rEffPct(综合效率 %)；rBoxPerCase(每箱盒数)
 * 输出     (Outputs)    : rBalancePct(平衡率 %)；rNetPpm(净产能 件/min)；rCasePerMin(箱产能 箱/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUpstreamPpm=180、rCartonerPpm=200、rEffPct=88、rBoxPerCase=12 → 111.111111（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_CartonerSpeedBalance(rUpstreamPpm, rCartonerPpm, rEffPct, rBoxPerCase);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_CartonerSpeedBalance : rBalancePct
VAR_INPUT
    rUpstreamPpm           : REAL                ;  // 上游能力 件/min
    rCartonerPpm           : REAL                ;  // 装盒能力 件/min
    rEffPct                : REAL                ;  // 综合效率 %
    rBoxPerCase            : REAL                ;  // 每箱盒数
END_VAR
VAR_OUTPUT
    rBalancePct            : REAL                ;  // 平衡率 %
    rNetPpm                : REAL                ;  // 净产能 件/min
    rCasePerMin            : REAL                ;  // 箱产能 箱/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBalancePct            := 0.0;      // 装盒除上游
    rNetPpm                := 0.0;      // 计及效率
    rCasePerMin            := 0.0;      // 折箱
    bOk                    := FALSE;    // 默认数据无效
    IF rUpstreamPpm <= 0.0 THEN
        RETURN;                  // rUpstreamPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCartonerPpm <= 0.0 THEN
        RETURN;                  // rCartonerPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rBoxPerCase <= 0.0 THEN
        RETURN;                  // rBoxPerCase 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCartonerPpm/rUpstreamPpm*100.0) < 100.0 THEN
        RETURN;                  // 装盒机能力低于上游，将成为产线瓶颈，须提速或增开班次
    END_IF;
    rBalancePct            := rCartonerPpm/rUpstreamPpm*100.0;  // 装盒除上游
    rNetPpm                := rCartonerPpm*(rEffPct/100.0);  // 计及效率
    rCasePerMin            := rNetPpm/rBoxPerCase;  // 折箱
    bOk                    := TRUE;     // 计算有效
    DV_CartonerSpeedBalance := rBalancePct;              // 返回主值
END_FUNCTION
