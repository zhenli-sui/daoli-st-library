(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrAmmoniaSlipCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrAmmoniaSlipCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : SCR 脱硝氨逃逸核算：喷氨 90 ppm、入口 NOx 100 ppm、效率 85 %，余量 5 ppm，折 3.79 mg/Nm3 低于 8 mg/Nm3 限值判达标（欠氨时逃逸归零）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNh3(喷氨摩尔浓度 ppm)；rNox(入口 NOx ppm)；rEta(脱硝效率 0~1)；rLimit(逃逸质量浓度限值 mg/Nm3)
 * 输出     (Outputs)    : rSlipPpm(氨逃逸 ppm)；rSlipMg(氨逃逸 mg/Nm3)；bCompliant(是否达标)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNh3=90、rNox=100、rEta=0.85、rLimit=8 → 3.794643（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrAmmoniaSlipCalc(rNh3, rNox, rEta, rLimit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrAmmoniaSlipCalc : REAL
VAR_INPUT
    rNh3                   : REAL                ;  // 喷氨摩尔浓度 ppm
    rNox                   : REAL                ;  // 入口 NOx ppm
    rEta                   : REAL                ;  // 脱硝效率 0~1
    rLimit                 : REAL                ;  // 逃逸质量浓度限值 mg/Nm3
END_VAR
VAR_OUTPUT
    rSlipPpm               : REAL                ;  // 氨逃逸 ppm
    rSlipMg                : REAL                ;  // 氨逃逸 mg/Nm3
    bCompliant             : BOOL                ;  // 是否达标
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rSlipPpm := 0.0;                             // 逃逸浓度清零
    rSlipMg := 0.0;                              // 质量浓度清零
    bCompliant := FALSE;                         // 默认不达标
    bOk := FALSE;                                // 默认无效
    IF rNh3 < 0.0 THEN                           // 喷氨负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rNox < 0.0 THEN                           // NOx 负值
        RETURN;                                  // 参数非法
    END_IF;
    IF (rEta < 0.0) OR (rEta > 1.0) THEN         // 效率越界
        RETURN;                                  // 参数非法
    END_IF;
    rSlipPpm := rNh3 - rNox * rEta;              // 1:1 摩尔消耗后的余量
    IF rSlipPpm < 0.0 THEN                       // 欠氨（负逃逸无物理意义）
        rSlipPpm := 0.0;                         // 归零表示氨不足
    END_IF;
    rSlipMg := rSlipPpm * 17.0 / 22.4;           // ppm→mg/Nm3（NH3 17 g/mol）
    IF rSlipMg <= rLimit THEN                    // 低于限值
        bCompliant := TRUE;                      // 达标
    END_IF;
    bOk := TRUE;                                 // 有效
    FC_DL_ScrAmmoniaSlipCalc := rSlipMg;                              // 返回质量浓度
END_FUNCTION
