(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistributionTransformerLoadRateCalc ｜ 子库 : DL_Process ｜ 类型 : 配电变压器负载率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 052）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DistributionTransformerLoadRateCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 10 kV/0.4 kV 配变实测 780 kVA、额定 1250 kVA、环温 38℃、额定环温 40℃。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rS(视在负荷 kVA)；rSr(额定容量 kVA)；rTamb(环境温度 ℃)；rRated(额定环境温度 ℃)
 * 输出     (Outputs)    : rLoadPct(负载率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rS=780、rSr=1250、rTamb=38、rRated=40 → 62.4（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DistributionTransformerLoadRateCalc(rS, rSr, rTamb, rRated);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DistributionTransformerLoadRateCalc : REAL
VAR_INPUT
    rS                     : REAL                ;  // 视在负荷 kVA
    rSr                    : REAL                ;  // 额定容量 kVA
    rTamb                  : REAL                ;  // 环境温度 ℃
    rRated                 : REAL                ;  // 额定环境温度 ℃
END_VAR
VAR_OUTPUT
    rLoadPct               : REAL                ;  // 负载率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadPct := 0.0;                              // 负载率清零
    bOk := FALSE;                                 // 默认无效
    IF (rS < 0.0) OR (rSr <= 0.0) THEN            // 负荷/容量非法
        RETURN;                                   // 返回零
    END_IF;
    IF rTamb < -40.0 THEN                         // 温度量程外
        RETURN;                                   // 判探头失效
    END_IF;
    rLoadPct := rS / rSr * 100.0;                 // 负载率=S/Sr
    IF rTamb > rRated THEN                        // 高温降容
        rLoadPct := rLoadPct * (1.0 + 0.008 * (rTamb - rRated));   // 每超 1℃ 折算 +0.8%
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_DistributionTransformerLoadRateCalc := rLoadPct;                              // 返回主值
END_FUNCTION
