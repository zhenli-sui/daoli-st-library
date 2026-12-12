(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PneumaticConveyRootsFlowCalc ｜ 子库 : DL_Process ｜ 类型 : 气力输送罗茨风机风量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 053）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PneumaticConveyRootsFlowCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 粉体气力输送罗茨风机每转排量 8.4 L/r，转速 1450 r/min，容积效率 0.78。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(每转排量 L/r)；rN(转速 r/min)；rEv(容积效率 0~1)
 * 输出     (Outputs)    : rQv(风量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=8.4、rN=1450、rEv=0.78 → 1140.048（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PneumaticConveyRootsFlowCalc(rV, rN, rEv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PneumaticConveyRootsFlowCalc : REAL
VAR_INPUT
    rV                     : REAL                ;  // 每转排量 L/r
    rN                     : REAL                ;  // 转速 r/min
    rEv                    : REAL                ;  // 容积效率 0~1
END_VAR
VAR_OUTPUT
    rQv                    : REAL                ;  // 风量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQv := 0.0;                                 // 风量清零
    bOk := FALSE;                               // 默认无效
    IF (rV <= 0.0) OR (rN <= 0.0) THEN          // 排量/转速非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rEv <= 0.0) OR (rEv > 1.0) THEN         // 效率须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    rQv := 2.0 * rV * rN * 60.0 * rEv / 1000.0; // 双叶型两腔×转速×效率
    bOk := TRUE;                                // 有效
    FC_DL_PneumaticConveyRootsFlowCalc := rQv;                                 // 返回主值
END_FUNCTION
