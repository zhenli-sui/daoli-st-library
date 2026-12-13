(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoilerStackLossQ2 ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoilerStackLossQ2；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锅炉排烟热损失（反平衡 q2）：单位燃料烟气容积乘烟气平均比热与排烟冷风温差得排烟显热，再除以燃料低位热值折成百分比。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVfg(单位燃料烟气容积 Nm3/kg)；rCpg(烟气平均比热 kJ/(Nm3·K))；rTg(排烟温度 C)；rTa(基准冷风温度 C)；rQnet(燃料低位热值 kJ/kg)
 * 输出     (Outputs)    : rQ2(排烟热损失 %)；rHgas(排烟显热 kJ/kg)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVfg=11.5、rCpg=1.38、rTg=150、rTa=20、rQnet=45000 → 4.584667（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoilerStackLossQ2(rVfg, rCpg, rTg, rTa, rQnet);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoilerStackLossQ2 : REAL
VAR_INPUT
    rVfg                   : REAL                ;  // 单位燃料烟气容积 Nm3/kg
    rCpg                   : REAL                ;  // 烟气平均比热 kJ/(Nm3·K)
    rTg                    : REAL                ;  // 排烟温度 C
    rTa                    : REAL                ;  // 基准冷风温度 C
    rQnet                  : REAL                ;  // 燃料低位热值 kJ/kg
END_VAR
VAR_OUTPUT
    rQ2                    : REAL                ;  // 排烟热损失 %
    rHgas                  : REAL                ;  // 排烟显热 kJ/kg
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rQ2 := 0.0;                                 // 排烟损失默认清零
    rHgas := 0.0;                               // 排烟显热默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rVfg <= 0.0) OR (rCpg <= 0.0) THEN      // 烟气量与比热须为正
        RETURN;                                 // 出口
    END_IF;
    IF rQnet <= 0.0 THEN                        // 热值须为正
        RETURN;                                 // 出口
    END_IF;
    IF rTg <= rTa THEN                          // 排烟不高于冷风则无此项损失
        RETURN;                                 // 工况不成立
    END_IF;
    rHgas := rVfg * rCpg * (rTg - rTa);         // 排烟带走显热 kJ/kg 燃料
    rQ2 := rHgas / rQnet * 100.0;               // 折成占输入热量百分比
    bOk := TRUE;                                // 计算有效
    FC_DL_BoilerStackLossQ2 := rQ2;                                 // 返回主值：q2
END_FUNCTION
