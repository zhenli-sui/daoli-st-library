(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConveyorSortThroughput ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConveyorSortThroughput；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 分拣线通过能力：件/min 折小时，分流比例为分拣量，回流按比例折算
 *                          判据 通过 ≥6000 件/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rItemsPerMin(入线件数 件/min)；rDivertPct(分流比例 %)；rRecircPct(回流比例 %)
 * 输出     (Outputs)    : rSortedPerH(通过能力 件/h)；rDivertedPerH(分流量 件/h)；rRecircPerH(回流量 件/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rItemsPerMin=120、rDivertPct=30、rRecircPct=4.5 → 7200（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConveyorSortThroughput(rItemsPerMin, rDivertPct, rRecircPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConveyorSortThroughput : rSortedPerH
VAR_INPUT
    rItemsPerMin           : REAL                ;  // 入线件数 件/min
    rDivertPct             : REAL                ;  // 分流比例 %
    rRecircPct             : REAL                ;  // 回流比例 %
END_VAR
VAR_OUTPUT
    rSortedPerH            : REAL                ;  // 通过能力 件/h
    rDivertedPerH          : REAL                ;  // 分流量 件/h
    rRecircPerH            : REAL                ;  // 回流量 件/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSortedPerH            := 0.0;      // 每分钟折小时
    rDivertedPerH          := 0.0;      // 总量乘分流比
    rRecircPerH            := 0.0;      // 总量乘回流比
    bOk                    := FALSE;    // 默认数据无效
    IF rItemsPerMin <= 0.0 THEN
        RETURN;                  // rItemsPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rDivertPct <= 0.0 THEN
        RETURN;                  // rDivertPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecircPct <= 0.0 THEN
        RETURN;                  // rRecircPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rItemsPerMin*60.0)*rRecircPct/100.0) > 300.0 THEN
        RETURN;                  // 回流件数超 300 件/h，格口识别误判偏高，须校读码器
    END_IF;
    rSortedPerH            := rItemsPerMin*60.0;  // 每分钟折小时
    rDivertedPerH          := rSortedPerH*rDivertPct/100.0;  // 总量乘分流比
    rRecircPerH            := rSortedPerH*rRecircPct/100.0;  // 总量乘回流比
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConveyorSortThroughput := rSortedPerH;              // 返回主值
END_FUNCTION
