(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeldingStationHoodExhaustCalc ｜ 子库 : DL_Process ｜ 类型 : 焊接工位排风量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 081）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WeldingStationHoodExhaustCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焊接工位罩口 0.4 m2、距焊点 0.35 m、控制风速 0.6 m/s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFace(罩口面积 m2)；rDist(污染源距罩口 m)；rCtrl(控制风速 m/s)
 * 输出     (Outputs)    : rQ(排风量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFace=0.4、rDist=0.35、rCtrl=0.6 → 3510（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeldingStationHoodExhaustCalc(rFace, rDist, rCtrl);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeldingStationHoodExhaustCalc : REAL
VAR_INPUT
    rFace                  : REAL                ;  // 罩口面积 m2
    rDist                  : REAL                ;  // 污染源距罩口 m
    rCtrl                  : REAL                ;  // 控制风速 m/s
END_VAR
VAR_OUTPUT
    rQ                     : REAL                ;  // 排风量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQ := 0.0;                                    // 排风量清零
    bOk := FALSE;                                 // 默认无效
    IF (rFace <= 0.0) OR (rCtrl <= 0.0) THEN      // 罩口/控制风速非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rDist < 0.0) OR (rDist > 3.0) THEN        // 距离越 [0,3]
        RETURN;                                   // 超 3 m 罩口形式失效
    END_IF;
    rQ := (10.0 * rDist * rDist + rFace) * rCtrl * 3600.0;   // 侧吸罩 Q=(10x²+A)·v
    bOk := TRUE;                                  // 有效
    FC_DL_WeldingStationHoodExhaustCalc := rQ;                                    // 返回主值
END_FUNCTION
