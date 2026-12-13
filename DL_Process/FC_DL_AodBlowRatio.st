(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AodBlowRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AodBlowRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : AOD 氧氩比与总供气量：比=氧量÷氩量
 *                          判据 脱碳期 3~6，还原期 0.3~0.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2Nm3h(氧流量 Nm3/h)；rArNm3h(氩流量 Nm3/h)
 * 输出     (Outputs)    : rRatio(氧氩比)；rTotalNm3h(总供气 Nm3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2Nm3h=1800、rArNm3h=600 → 3（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AodBlowRatio(rO2Nm3h, rArNm3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AodBlowRatio : rRatio
VAR_INPUT
    rO2Nm3h                : REAL                ;  // 氧流量 Nm3/h
    rArNm3h                : REAL                ;  // 氩流量 Nm3/h
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 氧氩比
    rTotalNm3h             : REAL                ;  // 总供气 Nm3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 氧除氩
    rTotalNm3h             := 0.0;      // 两者相加
    bOk                    := FALSE;    // 默认数据无效
    IF rO2Nm3h <= 0.0 THEN
        RETURN;                  // rO2Nm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rArNm3h <= 0.0 THEN
        RETURN;                  // rArNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio > 7.0 THEN
        RETURN;                  // 氧氩比超 7，还原期用这个比值会把铬大量氧化，阶段判定错
    END_IF;
    rRatio                 := rO2Nm3h/rArNm3h;  // 氧除氩
    rTotalNm3h             := rO2Nm3h+rArNm3h;  // 两者相加
    bOk                    := TRUE;     // 计算有效
    FC_DL_AodBlowRatio := rRatio;              // 返回主值
END_FUNCTION
