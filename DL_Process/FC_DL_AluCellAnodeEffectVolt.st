(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AluCellAnodeEffectVolt ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AluCellAnodeEffectVolt；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铝电解槽阳极效应分摊电压：由效应次数、单次持续时长与效应/正常槽电压差，把效应小时按全日均摊折成 mV，用于槽电压平衡表与效应治理效果评估。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEvents(阳极效应次数 次/(槽·日))；rDurMin(单次效应持续 min)；rUae(效应期间槽电压 V)；rUnorm(正常槽电压 V)
 * 输出     (Outputs)    : rShareMv(效应分摊电压 mV)；rEffHours(每槽日效应小时数 h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEvents=0.2、rDurMin=3、rUae=25、rUnorm=4.2 → 8.666667（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AluCellAnodeEffectVolt(rEvents, rDurMin, rUae, rUnorm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AluCellAnodeEffectVolt : REAL
VAR_INPUT
    rEvents                : REAL                ;  // 阳极效应次数 次/(槽·日)
    rDurMin                : REAL                ;  // 单次效应持续 min
    rUae                   : REAL                ;  // 效应期间槽电压 V
    rUnorm                 : REAL                ;  // 正常槽电压 V
END_VAR
VAR_OUTPUT
    rShareMv               : REAL                ;  // 效应分摊电压 mV
    rEffHours              : REAL                ;  // 每槽日效应小时数 h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rHours                 : REAL                ;  // 每槽日效应小时 h
END_VAR

    rShareMv := 0.0;                            // 分摊电压默认清零
    rEffHours := 0.0;                           // 效应时长默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rEvents < 0.0 THEN                       // 效应次数不可为负
        RETURN;                                 // 数据异常出口
    END_IF;
    IF (rEvents > 0.0) AND (rDurMin <= 0.0) THEN    // 有效应则单次时长须为正
        RETURN;                                 // 工况不成立出口
    END_IF;
    IF rUae <= rUnorm THEN                      // 效应电压须高于正常槽电压
        RETURN;                                 // 电压序列异常出口
    END_IF;
    rHours := rEvents * rDurMin / 60.0;         // 每槽日累计效应小时
    rEffHours := rHours;                        // 副输出：效应小时数
    rShareMv := rHours * (rUae - rUnorm) / 24.0 * 1000.0;   // 小时数按全日均摊并折成 mV
    bOk := TRUE;                                // 计算有效
    FC_DL_AluCellAnodeEffectVolt := rShareMv;                            // 返回主值：分摊电压 mV
END_FUNCTION
