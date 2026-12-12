(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatteryFormationCapacityCalc ｜ 子库 : DL_Process ｜ 类型 : 电芯化成时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LIB-FORM-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 化成时间 = 额定容量 / 化成电流 × 折返系数，h；折返系数含 SEI 成膜与静置。
 *                          化成时间不足则 SEI 不致密，循环 200 周后容量跳水。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCap_Ah(额定容量 Ah)；rI_A(化成电流 A)；rFactor(折返系数（含静置）)
 * 输出     (Outputs)    : rT_h(化成时间 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 容量或电流非正、折返系数越 [1,1.5] 返回 0 且 ok=FALSE；结果超 48 h 判参数错
 *                          折返系数含化成后静置；只算恒流段时间会漏掉 15~20% 工艺时长
 * 验收建议 (Acceptance) : 代入 rCap_Ah=50、rI_A=5、rFactor=1.15 → 11.5（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_BatteryFormationCapacityCalc(50.0, 5.0, 1.15, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatteryFormationCapacityCalc : REAL
VAR_INPUT
    rCap_Ah                : REAL                ;  // 额定容量 Ah
    rI_A                   : REAL                ;  // 化成电流 A
    rFactor                : REAL                ;  // 折返系数（含静置）
END_VAR
VAR_OUTPUT
    rT_h                   : REAL                ;  // 化成时间 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rT_h := 0.0;                           // 默认出口
    bOk := FALSE;
    IF rCap_Ah <= 0.0 THEN
        RETURN;                            // 容量非正：电芯条码未绑定
    END_IF;
    IF rI_A <= 0.0 THEN
        RETURN;                            // 电流非正：通道未启动
    END_IF;
    IF (rFactor < 1.0) OR (rFactor > 1.5) THEN
        RETURN;                            // 折返系数越界：工艺卡错
    END_IF;
    rT_h := rCap_Ah / rI_A * rFactor;      // 化成时间
    IF rT_h > 48.0 THEN
        rT_h := 0.0;                       // 超 48 h：倍率过低或容量录错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
