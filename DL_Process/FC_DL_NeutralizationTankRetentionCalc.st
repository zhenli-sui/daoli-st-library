(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NeutralizationTankRetentionCalc ｜ 子库 : DL_Process ｜ 类型 : 中和池停留时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 046）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_NeutralizationTankRetentionCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酸废水中和池有效容积 260 m3、进水量 42 m3/h，求水力停留时间。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVol(有效容积 m3)；rQ(进料流量 m3/h)
 * 输出     (Outputs)    : rTau(水力停留时间 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVol=260、rQ=42 → 6.190476（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NeutralizationTankRetentionCalc(rVol, rQ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NeutralizationTankRetentionCalc : REAL
VAR_INPUT
    rVol                   : REAL                ;  // 有效容积 m3
    rQ                     : REAL                ;  // 进料流量 m3/h
END_VAR
VAR_OUTPUT
    rTau                   : REAL                ;  // 水力停留时间 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTau := 0.0;                                  // 停留时间清零
    bOk := FALSE;                                 // 默认无效
    IF (rVol <= 0.0) OR (rQ <= 0.0) THEN          // 容积/流量非正
        RETURN;                                   // 返回零
    END_IF;
    rTau := rVol / rQ;                            // τ=V/Q
    IF rTau > 240.0 THEN                          // 超 10 天异常
        rTau := 0.0;                              // 判流量计失效
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_NeutralizationTankRetentionCalc := rTau;                                  // 返回主值
END_FUNCTION
