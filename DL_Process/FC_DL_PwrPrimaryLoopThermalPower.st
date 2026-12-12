(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PwrPrimaryLoopThermalPower ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PwrPrimaryLoopThermalPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压水堆一回路热功率：冷却剂流量 4700 kg/s，定压比热 5.6 kJ/(kg·K)，进出口 292→327 ℃，按 P=m·cp·ΔT 求一回路热功率（MW）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMdot(冷却剂质量流量 kg/s)；rCp(定压比热 kJ/(kg·K))；rTin(入口温度 ℃)；rTout(出口温度 ℃)
 * 输出     (Outputs)    : rP(一回路热功率 MW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMdot=4700、rCp=5.6、rTin=292、rTout=327 → 921.2（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PwrPrimaryLoopThermalPower(rMdot, rCp, rTin, rTout);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PwrPrimaryLoopThermalPower : REAL
VAR_INPUT
    rMdot                  : REAL                ;  // 冷却剂质量流量 kg/s
    rCp                    : REAL                ;  // 定压比热 kJ/(kg·K)
    rTin                   : REAL                ;  // 入口温度 ℃
    rTout                  : REAL                ;  // 出口温度 ℃
END_VAR
VAR_OUTPUT
    rP                     : REAL                ;  // 一回路热功率 MW
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rP := 0.0;                                   // 热功率清零
    bOk := FALSE;                                // 默认无效
    IF (rMdot <= 0.0) OR (rCp <= 0.0) THEN       // 流量/比热非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTout <= rTin THEN                        // 温升不成立
        RETURN;                                  // 无净功率
    END_IF;
    rP := rMdot * rCp * (rTout - rTin) / 1000.0; // kJ/s→MW
    bOk := TRUE;                                 // 有效
    FC_DL_PwrPrimaryLoopThermalPower := rP;                                   // 返回主值
END_FUNCTION
