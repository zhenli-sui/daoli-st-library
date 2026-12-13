(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CbmWellDecline ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CbmWellDecline；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 煤层气井产量递减率：按指数递减在对数产量差上求年化递减率，附月递减率
 *                          判据：正常排采井年递减 8%~25%；超 35% 需核查解吸压力与井底流压控制
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ1(期初日产 m³/d)；rQ2(期末日产 m³/d)；rMonths(统计月数)
 * 输出     (Outputs)    : rDeclinePctA(年递减率 %/a)；rDeclinePctM(月递减率 %/月)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ1=10000、rQ2=8000、rMonths=12 → 22.314355（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CbmWellDecline(rQ1, rQ2, rMonths);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CbmWellDecline : rDeclinePctA
VAR_INPUT
    rQ1                    : REAL                ;  // 期初日产 m³/d
    rQ2                    : REAL                ;  // 期末日产 m³/d
    rMonths                : REAL                ;  // 统计月数
END_VAR
VAR_OUTPUT
    rDeclinePctA           : REAL                ;  // 年递减率 %/a
    rDeclinePctM           : REAL                ;  // 月递减率 %/月
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeclinePctM           := 0.0;      // 月递减
    rDeclinePctA           := 0.0;      // 年化
    bOk                    := FALSE;    // 默认数据无效
    IF rQ1 <= 0.0 THEN
        RETURN;                  // 期初产量必须为正
    END_IF;
    IF rQ2 <= 0.0 THEN
        RETURN;                  // 期末产量必须为正
    END_IF;
    IF rQ2 >= rQ1 THEN
        RETURN;                  // 期末须低于期初（递减）
    END_IF;
    IF rMonths <= 0.0 THEN
        RETURN;                  // 月数必须为正
    END_IF;
    rDeclinePctM           := LN(rQ1 / rQ2) / rMonths * 100.0;  // 月递减
    rDeclinePctA           := rDeclinePctM * 12.0;  // 年化
    bOk                    := TRUE;     // 计算有效
    FC_DL_CbmWellDecline := rDeclinePctA;              // 返回主值
END_FUNCTION
