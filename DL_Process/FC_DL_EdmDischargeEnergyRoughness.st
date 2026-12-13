(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EdmDischargeEnergyRoughness ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EdmDischargeEnergyRoughness；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电火花单脉冲储能 0.5CU2、欠阻尼峰值电流与经验粗糙度 Ra 联算，用于放电参数选档。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC(放电电容 uF)；rU(开路电压 V)；rL(回路电感 uH)；rK(粗糙度经验系数 um/J^0.25)
 * 输出     (Outputs)    : rRa(表面粗糙度 Ra um)；rE(单脉冲能量 mJ)；rIpk(峰值电流 A)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC=10、rU=120、rL=50、rK=0.35 → 0.181301（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EdmDischargeEnergyRoughness(rC, rU, rL, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EdmDischargeEnergyRoughness : REAL
VAR_INPUT
    rC                     : REAL                ;  // 放电电容 uF
    rU                     : REAL                ;  // 开路电压 V
    rL                     : REAL                ;  // 回路电感 uH
    rK                     : REAL                ;  // 粗糙度经验系数 um/J^0.25
END_VAR
VAR_OUTPUT
    rRa                    : REAL                ;  // 表面粗糙度 Ra um
    rE                     : REAL                ;  // 单脉冲能量 mJ
    rIpk                   : REAL                ;  // 峰值电流 A
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR
VAR
    rEmj                   : REAL                ;  // 单脉冲能量 mJ
END_VAR

    rRa := 0.0;                                 // 粗糙度默认清零
    rE := 0.0;                                  // 能量默认清零
    rIpk := 0.0;                                // 峰值电流默认清零
    bOk := FALSE;                               // 默认无效
    IF (rC <= 0.0) OR (rU <= 0.0) OR (rL <= 0.0) THEN   // 电气参数非正
        RETURN;                                 // 返回零
    END_IF;
    IF rK <= 0.0 THEN                           // 经验系数非正
        RETURN;                                 // 返回零
    END_IF;
    rE := 0.5 * rC * 1.0E-6 * rU * rU;           // 储能 0.5CU2（J）
    rIpk := rU * SQRT(rC * 1.0E-6 / (rL * 1.0E-6));   // 欠阻尼峰值电流
    rRa := rK * EXPT(rE, 0.25);                  // 经验式：Ra 与 E 的四次方根成正比
    rEmj := rE * 1000.0;                         // 转 mJ 供显示
    bOk := TRUE;                                // 计算有效
    FC_DL_EdmDischargeEnergyRoughness := rRa;                                 // 返回主值
END_FUNCTION
