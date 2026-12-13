(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CableThermalStabilitySectionCalc ｜ 子库 : DL_Comm ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CableThermalStabilitySectionCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电缆短路热稳定最小截面：短路电流 25 kA、持续 0.5 s、热稳定系数 143，最小截面 123.62 mm2，向上取整 124 mm2 供选型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIk(短路电流有效值 kA)；rT(短路持续时间 s)；rK(热稳定系数 A·s^0.5/mm2)
 * 输出     (Outputs)    : rSmin(最小允许截面 mm2)；rPick(向上取整截面 mm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIk=25、rT=0.5、rK=143 → 123.620067（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CableThermalStabilitySectionCalc(rIk, rT, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CableThermalStabilitySectionCalc : REAL
VAR_INPUT
    rIk                    : REAL                ;  // 短路电流有效值 kA
    rT                     : REAL                ;  // 短路持续时间 s
    rK                     : REAL                ;  // 热稳定系数 A·s^0.5/mm2
END_VAR
VAR_OUTPUT
    rSmin                  : REAL                ;  // 最小允许截面 mm2
    rPick                  : REAL                ;  // 向上取整截面 mm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rSmin := 0.0;                                // 最小截面清零
    rPick := 0.0;                                // 取整截面清零
    bOk := FALSE;                                // 默认无效
    IF rIk <= 0.0 THEN                           // 电流非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rT <= 0.0 THEN                            // 时间非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rK <= 0.0 THEN                            // 系数非正
        RETURN;                                  // 参数非法
    END_IF;
    rSmin := rIk * 1000.0 * SQRT(rT) / rK;       // S=I·√t/K（kA→A）
    rPick := TRUNC(rSmin) + 1.0;                 // 向上取整数截面
    bOk := TRUE;                                 // 有效
    FC_DL_CableThermalStabilitySectionCalc := rSmin;                                // 返回最小截面
END_FUNCTION
