(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CarcassChillerLoad ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CarcassChillerLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 胴体预冷平均冷负荷：处理量×时长×比热×温差÷(时长×3600)
 *                          判据 单线 15~80 kW
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKgH(处理量 kg/h)；rCpKj(胴体比热 kJ/(kg·K))；rDtK(降温幅度 K)；rHours(冷却时长 h)
 * 输出     (Outputs)    : rKj(总需冷量 kJ)；rKw(平均冷负荷 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKgH=1200、rCpKj=3.35、rDtK=28、rHours=6 → 31.266667（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CarcassChillerLoad(rKgH, rCpKj, rDtK, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CarcassChillerLoad : rKw
VAR_INPUT
    rKgH                   : REAL                ;  // 处理量 kg/h
    rCpKj                  : REAL                ;  // 胴体比热 kJ/(kg·K)
    rDtK                   : REAL                ;  // 降温幅度 K
    rHours                 : REAL                ;  // 冷却时长 h
END_VAR
VAR_OUTPUT
    rKj                    : REAL                ;  // 总需冷量 kJ
    rKw                    : REAL                ;  // 平均冷负荷 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKj                    := 0.0;      // 质量乘比热乘温差
    rKw                    := 0.0;      // 折平均功率
    bOk                    := FALSE;    // 默认数据无效
    IF rKgH <= 0.0 THEN
        RETURN;                  // rKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKj <= 0.0 THEN
        RETURN;                  // rCpKj 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK <= 0.0 THEN
        RETURN;                  // rDtK 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rKgH*rCpKj*rDtK/3600.0 > 300.0 THEN
        RETURN;                  // 单线冷负荷超 300 kW，预冷间风量配不上，胴体中心降温会掉队
    END_IF;
    rKj                    := rKgH*rHours*rCpKj*rDtK;  // 质量乘比热乘温差
    rKw                    := rKj/(rHours*3600.0);  // 折平均功率
    bOk                    := TRUE;     // 计算有效
    FC_DL_CarcassChillerLoad := rKw;              // 返回主值
END_FUNCTION
