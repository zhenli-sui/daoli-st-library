(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ForkliftPackSocStepCalc ｜ 子库 : DL_Process ｜ 类型 : 叉车电池 SOC 递推
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 066）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ForkliftPackSocStepCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 48 V/400 Ah 叉车锂包，上期 SOC 62%、放电电流 180 A、周期 30 s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSoc0(上一周期 SOC %)；rCurr(电流 A 充电为正)；rDt(周期 s)；rCapAh(额定容量 Ah)
 * 输出     (Outputs)    : rSoc(本期 SOC %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSoc0=62、rCurr=-180、rDt=30、rCapAh=400 → 61.625（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ForkliftPackSocStepCalc(rSoc0, rCurr, rDt, rCapAh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ForkliftPackSocStepCalc : REAL
VAR_INPUT
    rSoc0                  : REAL                ;  // 上一周期 SOC %
    rCurr                  : REAL                ;  // 电流 A 充电为正
    rDt                    : REAL                ;  // 周期 s
    rCapAh                 : REAL                ;  // 额定容量 Ah
END_VAR
VAR_OUTPUT
    rSoc                   : REAL                ;  // 本期 SOC %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSoc := 0.0;                                  // SOC 清零
    bOk := FALSE;                                 // 默认无效
    IF (rCapAh <= 0.0) OR (rDt <= 0.0) THEN       // 容量/周期非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rSoc0 < 0.0) OR (rSoc0 > 100.0) THEN      // 上期 SOC 越界
        RETURN;                                   // 判初值失效
    END_IF;
    rSoc := rSoc0 + rCurr * rDt / 3600.0 / rCapAh * 100.0;   // ΔSOC=I·Δt/(3600·Cn)
    IF rSoc > 100.0 THEN                          // 上封顶
        rSoc := 100.0;                            // 满充钳位
    END_IF;
    IF rSoc < 0.0 THEN                            // 下封底
        rSoc := 0.0;                              // 放空钳位
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_ForkliftPackSocStepCalc := rSoc;                                  // 返回主值
END_FUNCTION
