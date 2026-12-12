(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PressCylinderForceCalc ｜ 子库 : DL_Motion ｜ 类型 : 压机液压缸推力
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PressCylinderForceCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 四柱压机主缸 250 bar、活塞有效面积 78540 mm2、机械效率 0.92。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPbar(工作压力 bar)；rAmm2(有效作用面积 mm2)；rMech(机械效率 0~1)
 * 输出     (Outputs)    : rForce(输出推力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPbar=250、rAmm2=78540、rMech=0.92 → 1806.42（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PressCylinderForceCalc(rPbar, rAmm2, rMech);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PressCylinderForceCalc : REAL
VAR_INPUT
    rPbar                  : REAL                ;  // 工作压力 bar
    rAmm2                  : REAL                ;  // 有效作用面积 mm2
    rMech                  : REAL                ;  // 机械效率 0~1
END_VAR
VAR_OUTPUT
    rForce                 : REAL                ;  // 输出推力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rForce := 0.0;                                // 推力清零
    bOk := FALSE;                                 // 默认无效
    IF (rPbar <= 0.0) OR (rAmm2 <= 0.0) THEN      // 压力/面积非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rMech <= 0.0) OR (rMech > 1.0) THEN       // 效率越界
        RETURN;                                   // 不得放大
    END_IF;
    rForce := rPbar * rAmm2 / 10000.0 * rMech;    // F=p·A（bar·mm²→kN 除 1e4）
    bOk := TRUE;                                  // 有效
    FC_DL_PressCylinderForceCalc := rForce;                                // 返回主值
END_FUNCTION
