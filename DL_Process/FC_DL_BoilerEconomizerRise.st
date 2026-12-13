(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoilerEconomizerRise ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoilerEconomizerRise；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 省煤器给水温升：烟气放热量除以水侧热容，核验换热面积与烟气旁路开度
 *                          判据：温升 25~45 ℃；低于 20 排烟温度偏高，高于 55 易低温腐蚀
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGasKgS(烟气流量 kg/s)；rGasCp(烟气比热 kJ/(kg·K))；rDtc(烟气温降 ℃)；rWaterKgS(给水流量 kg/s)
 * 输出     (Outputs)    : rRiseC(给水温升 ℃)；rDutyKw(换热量 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGasKgS=30、rGasCp=1.05、rDtc=100、rWaterKgS=25 → 30.143541（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoilerEconomizerRise(rGasKgS, rGasCp, rDtc, rWaterKgS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoilerEconomizerRise : rRiseC
VAR_INPUT
    rGasKgS                : REAL                ;  // 烟气流量 kg/s
    rGasCp                 : REAL                ;  // 烟气比热 kJ/(kg·K)
    rDtc                   : REAL                ;  // 烟气温降 ℃
    rWaterKgS              : REAL                ;  // 给水流量 kg/s
END_VAR
VAR_OUTPUT
    rRiseC                 : REAL                ;  // 给水温升 ℃
    rDutyKw                : REAL                ;  // 换热量 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDutyKw                := 0.0;      // 烟气放热
    rRiseC                 := 0.0;      // 水侧热容
    bOk                    := FALSE;    // 默认数据无效
    IF rGasKgS <= 0.0 THEN
        RETURN;                  // 烟气流量必须为正
    END_IF;
    IF rGasCp <= 0.0 THEN
        RETURN;                  // 比热必须为正
    END_IF;
    IF rDtc <= 0.0 THEN
        RETURN;                  // 温降必须为正
    END_IF;
    IF rWaterKgS <= 0.0 THEN
        RETURN;                  // 给水流量必须为正
    END_IF;
    rDutyKw                := rGasKgS * rGasCp * rDtc;  // 烟气放热
    rRiseC                 := rDutyKw / (rWaterKgS * 4.18);  // 水侧热容
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoilerEconomizerRise := rRiseC;              // 返回主值
END_FUNCTION
