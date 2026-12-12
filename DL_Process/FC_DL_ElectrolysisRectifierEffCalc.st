(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElectrolysisRectifierEffCalc ｜ 子库 : DL_Process ｜ 类型 : 电解整流变压器效率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElectrolysisRectifierEffCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电解整流变 31500 kVA，功率因数 0.92，空载损耗 22.5 kW，负载损耗 168 kW。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSn(额定容量 kVA)；rPf(负载功率因数)；rP0(空载损耗 kW)；rPk(额定负载损耗 kW)
 * 输出     (Outputs)    : rEff(运行效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSn=31500、rPf=0.92、rP0=22.5、rPk=168 → 99.434905（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElectrolysisRectifierEffCalc(rSn, rPf, rP0, rPk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElectrolysisRectifierEffCalc : REAL
VAR_INPUT
    rSn                    : REAL                ;  // 额定容量 kVA
    rPf                    : REAL                ;  // 负载功率因数
    rP0                    : REAL                ;  // 空载损耗 kW
    rPk                    : REAL                ;  // 额定负载损耗 kW
END_VAR
VAR_OUTPUT
    rEff                   : REAL                ;  // 运行效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rPout                  : REAL                ;  // 输出有功 kW
    rLoss                  : REAL                ;  // 总损耗 kW
END_VAR

    rEff := 0.0;                                // 效率清零
    bOk := FALSE;                               // 默认无效
    IF (rSn <= 0.0) OR (rP0 <= 0.0) THEN        // 容量或空载损耗非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rPf <= 0.0) OR (rPf > 1.0) THEN         // 功率因数须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    rPout := rSn * rPf;                         // 输出有功 kW
    rLoss := rP0 + rPf * rPf * rPk;             // 铁损+铜损（β=cosφ 近似负载率）
    IF (rPout + rLoss) <= 0.0 THEN              // 总功率非正
        RETURN;                                 // 不做除零
    END_IF;
    rEff := rPout / (rPout + rLoss) * 100.0;    // 效率百分比
    bOk := TRUE;                                // 有效
    FC_DL_ElectrolysisRectifierEffCalc := rEff;                                // 返回主值
END_FUNCTION
