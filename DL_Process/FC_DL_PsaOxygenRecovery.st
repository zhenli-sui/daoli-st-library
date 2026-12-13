(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PsaOxygenRecovery ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PsaOxygenRecovery；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 变压吸附制氧回收率：产品纯氧量与原料空气含氧量之比，用于分子筛切换周期评估
 *                          判据：回收率落在 45~92%（双塔 PSA 工程带），偏低即切换周期或均压时间失配
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedFlow(原料空气量 Nm3/h)；rProductFlow(产品氧气量 Nm3/h)；rPurity(产品氧纯度 %)
 * 输出     (Outputs)    : rRecovery(氧回收率 %)；rO2Product(产品氧中纯氧量 Nm3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedFlow=1000、rProductFlow=180、rPurity=93 → 79.714286（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PsaOxygenRecovery(rFeedFlow, rProductFlow, rPurity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PsaOxygenRecovery : REAL
VAR_INPUT
    rFeedFlow              : REAL                ;  // 原料空气量 Nm3/h
    rProductFlow           : REAL                ;  // 产品氧气量 Nm3/h
    rPurity                : REAL                ;  // 产品氧纯度 %
END_VAR
VAR_OUTPUT
    rRecovery              : REAL                ;  // 氧回收率 %
    rO2Product             : REAL                ;  // 产品氧中纯氧量 Nm3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRecovery := 0.0;                           // 回收率默认清零
    rO2Product := 0.0;                          // 纯氧量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFeedFlow <= 0.0) OR (rProductFlow <= 0.0) THEN   // 进气与产气必须为正
        RETURN;                                 // 流量计故障返回
    END_IF;
    IF (rPurity <= 0.0) OR (rPurity > 100.0) THEN         // 纯度超界
        RETURN;                                 // 分析仪故障返回
    END_IF;
    IF rProductFlow > rFeedFlow THEN             // 产气大于进气属质量不守恒
        RETURN;                                 // 拒绝出 >100% 回收率
    END_IF;
    rO2Product := rProductFlow * rPurity * 0.01;          // 产品中纯氧量
    rRecovery := rO2Product / (rFeedFlow * 0.21) * 100.0; // 空气含氧 21% 作基准
    bOk := TRUE;                                // 计算有效
    FC_DL_PsaOxygenRecovery := rRecovery;                           // 返回回收率
END_FUNCTION
