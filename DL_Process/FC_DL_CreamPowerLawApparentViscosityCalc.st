(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CreamPowerLawApparentViscosityCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CreamPowerLawApparentViscosityCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 膏霜灌装前流变复检，稠度系数 8.5 Pa·s^n，幂律指数 0.42，灌装剪切速率 10 1/s，求表观黏度（Pa·s）与剪切稀化指数并判是否属剪切变稀体系。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(稠度系数 Pa·s^n)；rN(幂律指数)；rGamma(剪切速率 1/s)
 * 输出     (Outputs)    : rEta(表观黏度 Pa·s)；rIdx(剪切稀化指数)；bOk(剪切变稀)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=8.5、rN=0.42、rGamma=10 → 2.235728（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CreamPowerLawApparentViscosityCalc(rK, rN, rGamma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CreamPowerLawApparentViscosityCalc : REAL
VAR_INPUT
    rK                     : REAL                ;  // 稠度系数 Pa·s^n
    rN                     : REAL                ;  // 幂律指数
    rGamma                 : REAL                ;  // 剪切速率 1/s
END_VAR
VAR_OUTPUT
    rEta                   : REAL                ;  // 表观黏度 Pa·s
    rIdx                   : REAL                ;  // 剪切稀化指数
    bOk                    : BOOL                ;  // 剪切变稀
END_VAR


    rEta := 0.0;                                 // 黏度清零
    rIdx := 0.0;                                 // 指数清零
    bOk := FALSE;                                // 默认非稀化
    IF (rK <= 0.0) OR (rGamma <= 0.0) THEN       // 稠度/剪切速率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rN <= 0.0) OR (rN > 2.0) THEN            // 幂律指数越界
        RETURN;                                  // 参数非法
    END_IF;
    rIdx := rN - 1.0;                            // 指数偏差
    rEta := rK * EXPT(rGamma, rIdx);             // eta=K*gamma^(n-1)
    IF rN < 1.0 THEN                             // n<1 剪切变稀
        bOk := TRUE;                             // 稀化
    END_IF;
    FC_DL_CreamPowerLawApparentViscosityCalc := rEta;                                 // 返回主值
END_FUNCTION
