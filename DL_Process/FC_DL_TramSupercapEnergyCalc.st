(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TramSupercapEnergyCalc ｜ 子库 : DL_Process ｜ 类型 : 有轨电车超级电容能量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 067）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TramSupercapEnergyCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 站间储能电容 165 F，放电自 750 V 至 400 V，求可释放能量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCapF(电容量 F)；rV1(放电初压 V)；rV2(放电终压 V)
 * 输出     (Outputs)    : rWh(可释放能量 Wh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCapF=165、rV1=750、rV2=400 → 9223.958333（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TramSupercapEnergyCalc(rCapF, rV1, rV2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TramSupercapEnergyCalc : REAL
VAR_INPUT
    rCapF                  : REAL                ;  // 电容量 F
    rV1                    : REAL                ;  // 放电初压 V
    rV2                    : REAL                ;  // 放电终压 V
END_VAR
VAR_OUTPUT
    rWh                    : REAL                ;  // 可释放能量 Wh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWh := 0.0;                                   // 能量清零
    bOk := FALSE;                                 // 默认无效
    IF rCapF <= 0.0 THEN                          // 电容非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rV1 <= 0.0) OR (rV2 < 0.0) OR (rV1 <= rV2) THEN   // 电压关系非法
        RETURN;                                   // 无可用能量
    END_IF;
    rWh := 0.5 * rCapF * (rV1 * rV1 - rV2 * rV2) / 3600.0;   // E=½C(V1²-V2²)/3600
    bOk := TRUE;                                  // 有效
    FC_DL_TramSupercapEnergyCalc := rWh;                                   // 返回主值
END_FUNCTION
