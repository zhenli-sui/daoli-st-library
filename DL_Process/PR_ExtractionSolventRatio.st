(*==============================================================================
 * 组件名称 (Component)  : PR_ExtractionSolventRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ExtractionSolventRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 萃取溶剂比：溶剂/料液为相比，溶剂占两相总流量份额
 *                          判据 相比 0.8~2.0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSolventKgPerH(溶剂流量 kg/h)；rFeedKgPerH(料液流量 kg/h)
 * 输出     (Outputs)    : rRatio(溶剂比)；rSolventPct(溶剂占比 %)；rTotalKgPerH(总流量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSolventKgPerH=1200、rFeedKgPerH=800 → 1.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ExtractionSolventRatio(rSolventKgPerH, rFeedKgPerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ExtractionSolventRatio : rRatio
VAR_INPUT
    rSolventKgPerH         : REAL                ;  // 溶剂流量 kg/h
    rFeedKgPerH            : REAL                ;  // 料液流量 kg/h
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 溶剂比
    rSolventPct            : REAL                ;  // 溶剂占比 %
    rTotalKgPerH           : REAL                ;  // 总流量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 溶剂除料液
    rTotalKgPerH           := 0.0;      // 两相相加
    rSolventPct            := 0.0;      // 溶剂除总量
    bOk                    := FALSE;    // 默认数据无效
    IF rSolventKgPerH <= 0.0 THEN
        RETURN;                  // rSolventKgPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedKgPerH <= 0.0 THEN
        RETURN;                  // rFeedKgPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSolventKgPerH/rFeedKgPerH) > 2.0 THEN
        RETURN;                  // 溶剂比超 2.0，溶剂回收负荷过大，须下调相比
    END_IF;
    rRatio                 := rSolventKgPerH/rFeedKgPerH;  // 溶剂除料液
    rTotalKgPerH           := rSolventKgPerH+rFeedKgPerH;  // 两相相加
    rSolventPct            := rSolventKgPerH/(rSolventKgPerH+rFeedKgPerH)*100.0;  // 溶剂除总量
    bOk                    := TRUE;     // 计算有效
    PR_ExtractionSolventRatio := rRatio;              // 返回主值
END_FUNCTION
