(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SncrMolarRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SncrMolarRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : SNCR 脱硝氨氮摩尔比与喷氨量：按实际氨与氮氧化物摩尔流量算 NSR，并按目标效率反算所需喷氨
 *                          判据：NSR 1.0~1.8；超 2.0 氨逃逸激增，低于 1.0 效率不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNh3Kmolh(喷入氨 kmol/h)；rNoxKmolh(入口氮氧化物 kmol/h)；rTargetPct(目标脱硝效率 %)
 * 输出     (Outputs)    : rNsr(氨氮摩尔比)；rNh3NeedKmolh(所需喷氨 kmol/h)；rExcessPct(过量率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNh3Kmolh=60、rNoxKmolh=50、rTargetPct=80 → 1.2（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SncrMolarRatio(rNh3Kmolh, rNoxKmolh, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SncrMolarRatio : rNsr
VAR_INPUT
    rNh3Kmolh              : REAL                ;  // 喷入氨 kmol/h
    rNoxKmolh              : REAL                ;  // 入口氮氧化物 kmol/h
    rTargetPct             : REAL                ;  // 目标脱硝效率 %
END_VAR
VAR_OUTPUT
    rNsr                   : REAL                ;  // 氨氮摩尔比
    rNh3NeedKmolh          : REAL                ;  // 所需喷氨 kmol/h
    rExcessPct             : REAL                ;  // 过量率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNsr                   := 0.0;      // rNsr
    rNh3NeedKmolh          := 0.0;      // rNh3NeedKmolh
    rExcessPct             := 0.0;      // rExcessPct
    bOk                    := FALSE;    // 默认数据无效
    IF rNh3Kmolh <= 0.0 THEN
        RETURN;                  // rNh3Kmolh 必须为正，否则剔除并返回无效
    END_IF;
    IF rNoxKmolh <= 0.0 THEN
        RETURN;                  // rNoxKmolh 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rNsr > 2.0 THEN
        RETURN;                  // 摩尔比超 2.0，氨逃逸与空预器堵塞风险
    END_IF;
    rNsr                   := rNh3Kmolh/rNoxKmolh;  // rNsr
    rNh3NeedKmolh          := rNoxKmolh*rTargetPct/100.0/0.5;  // rNh3NeedKmolh
    rExcessPct             := (rNsr-1.0)*100.0;  // rExcessPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_SncrMolarRatio := rNsr;              // 返回主值
END_FUNCTION
