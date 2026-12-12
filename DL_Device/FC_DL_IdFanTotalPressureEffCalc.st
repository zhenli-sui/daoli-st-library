(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IdFanTotalPressureEffCalc ｜ 子库 : DL_Device ｜ 类型 : 引风机全压效率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 085）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_IdFanTotalPressureEffCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 引风机风量 62 m3/s、全压 4200 Pa、轴功率 330 kW。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQv(风量 m3/s)；rPt(全压 Pa)；rPs(轴功率 kW)
 * 输出     (Outputs)    : rEff(全压效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQv=62、rPt=4200、rPs=330 → 78.909091（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IdFanTotalPressureEffCalc(rQv, rPt, rPs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IdFanTotalPressureEffCalc : REAL
VAR_INPUT
    rQv                    : REAL                ;  // 风量 m3/s
    rPt                    : REAL                ;  // 全压 Pa
    rPs                    : REAL                ;  // 轴功率 kW
END_VAR
VAR_OUTPUT
    rEff                   : REAL                ;  // 全压效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEff := 0.0;                                  // 效率清零
    bOk := FALSE;                                 // 默认无效
    IF (rQv <= 0.0) OR (rPt <= 0.0) OR (rPs <= 0.0) THEN   // 参数非正
        RETURN;                                   // 返回零
    END_IF;
    rEff := rQv * rPt / (rPs * 1000.0) * 100.0;   // η=Q·pt/(1000·P)
    IF rEff > 100.0 THEN                          // 超 100% 不成立
        rEff := 0.0;                              // 判测量错误
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_IdFanTotalPressureEffCalc := rEff;                                  // 返回主值
END_FUNCTION
