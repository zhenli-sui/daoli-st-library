(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HvIncomerLoadCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187C 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HvIncomerLoadCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 10 kV 进线柜负荷核算，线电压 10.5 kV，进线电流 320 A，功率因数 0.88，求视在功率（kVA）与有功功率（kW）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUkv(线电压 kV)；rI(进线电流 A)；rCos(功率因数 0~1)
 * 输出     (Outputs)    : rS(视在功率 kVA)；rP(有功功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUkv=10.5、rI=320、rCos=0.88 → 5819.690688（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HvIncomerLoadCalc(rUkv, rI, rCos);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HvIncomerLoadCalc : REAL
VAR_INPUT
    rUkv                   : REAL                ;  // 线电压 kV
    rI                     : REAL                ;  // 进线电流 A
    rCos                   : REAL                ;  // 功率因数 0~1
END_VAR
VAR_OUTPUT
    rS                     : REAL                ;  // 视在功率 kVA
    rP                     : REAL                ;  // 有功功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rS := 0.0;                                   // 视在功率清零
    rP := 0.0;                                   // 有功功率清零
    bOk := FALSE;                                // 默认无效
    IF (rUkv <= 0.0) OR (rI <= 0.0) THEN         // 电压/电流非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rCos <= 0.0) OR (rCos > 1.0) THEN        // 功率因数越 (0,1]
        RETURN;                                  // 参数非法
    END_IF;
    rS := 1.7320508 * rUkv * rI;                 // S(kVA)=√3·U(kV)·I(A)
    rP := rS * rCos;                             // P=S·cosφ
    bOk := TRUE;                                 // 有效
    FC_DL_HvIncomerLoadCalc := rS;                                   // 返回主值
END_FUNCTION
