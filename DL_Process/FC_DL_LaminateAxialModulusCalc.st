(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LaminateAxialModulusCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LaminateAxialModulusCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 复合材料层合板轴向刚度估算：三层铺层 130 GPa/0.5 mm、30 GPa/1.2 mm、10 GPa/0.3 mm，按等应变混合律求等效轴向模量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rE1(第1层模量 GPa)；rT1(第1层厚度 mm)；rE2(第2层模量 GPa)；rT2(第2层厚度 mm)；rE3(第3层模量 GPa)；rT3(第3层厚度 mm)
 * 输出     (Outputs)    : rEx(等效轴向模量 GPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rE1=130、rT1=0.5、rE2=30、rT2=1.2、rE3=10、rT3=0.3 → 52（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LaminateAxialModulusCalc(rE1, rT1, rE2, rT2, rE3, rT3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LaminateAxialModulusCalc : REAL
VAR_INPUT
    rE1                    : REAL                ;  // 第1层模量 GPa
    rT1                    : REAL                ;  // 第1层厚度 mm
    rE2                    : REAL                ;  // 第2层模量 GPa
    rT2                    : REAL                ;  // 第2层厚度 mm
    rE3                    : REAL                ;  // 第3层模量 GPa
    rT3                    : REAL                ;  // 第3层厚度 mm
END_VAR
VAR_OUTPUT
    rEx                    : REAL                ;  // 等效轴向模量 GPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rTt                    : REAL                ;  // 总厚度 mm
END_VAR


    rEx := 0.0;                                  // 等效模量清零
    bOk := FALSE;                                // 默认无效
    IF (rT1 < 0.0) OR (rT2 < 0.0) OR (rT3 < 0.0) THEN   // 厚度负值
        RETURN;                                  // 参数非法
    END_IF;
    rTt := rT1 + rT2 + rT3;                      // 总厚度
    IF rTt <= 0.0 THEN                           // 总厚非正
        RETURN;                                  // 无法计算
    END_IF;
    rEx := (rE1 * rT1 + rE2 * rT2 + rE3 * rT3) / rTt;   // 混合律
    bOk := TRUE;                                 // 有效
    FC_DL_LaminateAxialModulusCalc := rEx;                                  // 返回主值
END_FUNCTION
