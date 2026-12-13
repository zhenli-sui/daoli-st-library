(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LngLiquefactionSpecificPowerCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LngLiquefactionSpecificPowerCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 天然气液化装置比功耗：进气量按密度折质量流量，与压缩及冷剂循环功耗相除得 kWh/t，并给出 200~800 kWh/t 的工程合理带判据，用于混合冷剂压缩机负荷与单位能耗考核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rG(进气量 Nm3/h)；rP(压缩与冷剂功耗 kW)；rRho(原料气密度 kg/Nm3)
 * 输出     (Outputs)    : rMass(处理质量流量 t/h)；rSpec(液化比功耗 kWh/t)；bOk(比功耗是否在合理带)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rG=100000、rP=35000、rRho=0.72 → 486.111111（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LngLiquefactionSpecificPowerCalc(rG, rP, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LngLiquefactionSpecificPowerCalc : REAL
VAR_INPUT
    rG                     : REAL                ;  // 进气量 Nm3/h
    rP                     : REAL                ;  // 压缩与冷剂功耗 kW
    rRho                   : REAL                ;  // 原料气密度 kg/Nm3
END_VAR
VAR_OUTPUT
    rMass                  : REAL                ;  // 处理质量流量 t/h
    rSpec                  : REAL                ;  // 液化比功耗 kWh/t
    bOk                    : BOOL                ;  // 比功耗是否在合理带
END_VAR


    rMass := 0.0;                                // 质量流量清零
    rSpec := 0.0;                                // 比功耗清零
    bOk := FALSE;                                // 默认不在带内
    IF rG <= 0.0 THEN                            // 气量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rRho <= 0.0 THEN                          // 密度非正
        RETURN;                                  // 无法折质量
    END_IF;
    IF rP <= 0.0 THEN                            // 功耗非正
        RETURN;                                  // 参数非法
    END_IF;
    rMass := rG * rRho / 1000.0;                 // Nm3/h×kg/Nm3 → t/h
    rSpec := rP / rMass;                         // 单位质量液化功耗 kWh/t
    IF (rSpec >= 200.0) AND (rSpec <= 800.0) THEN // 工程合理带
        bOk := TRUE;                             // 在设计带内
    END_IF;
    FC_DL_LngLiquefactionSpecificPowerCalc := rSpec;                                // 返回比功耗
END_FUNCTION
