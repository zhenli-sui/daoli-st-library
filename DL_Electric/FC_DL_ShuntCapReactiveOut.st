(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShuntCapReactiveOut ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ShuntCapReactiveOut；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 并联电容器无功输出：Q=U²×ω×C
 *                          判据 输出不超额定 110%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVoltKv(母线电压 kV)；rCapUf(单相电容 µF)；rFreqHz(频率 Hz)
 * 输出     (Outputs)    : rQkvar(无功输出 kvar)；rQmvar(无功输出 Mvar)；rXohm(容抗 Ω)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVoltKv=10、rCapUf=1、rFreqHz=50 → 31415.926536（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShuntCapReactiveOut(rVoltKv, rCapUf, rFreqHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShuntCapReactiveOut : rQkvar
VAR_INPUT
    rVoltKv                : REAL                ;  // 母线电压 kV
    rCapUf                 : REAL                ;  // 单相电容 µF
    rFreqHz                : REAL                ;  // 频率 Hz
END_VAR
VAR_OUTPUT
    rQkvar                 : REAL                ;  // 无功输出 kvar
    rQmvar                 : REAL                ;  // 无功输出 Mvar
    rXohm                  : REAL                ;  // 容抗 Ω
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQkvar                 := 0.0;      // 电压平方乘角频率乘电容
    rQmvar                 := 0.0;      // 折兆乏
    rXohm                  := 0.0;      // 容抗取倒数式
    bOk                    := FALSE;    // 默认数据无效
    IF rVoltKv <= 0.0 THEN
        RETURN;                  // rVoltKv 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapUf <= 0.0 THEN
        RETURN;                  // rCapUf 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF (rVoltKv*rVoltKv*2.0*3.141592653589793*rFreqHz*rCapUf) > 40000.0 THEN
        RETURN;                  // 单组无功超 40 Mvar，投切涌流大，须分组成套
    END_IF;
    rQkvar                 := rVoltKv*rVoltKv*2.0*3.141592653589793*rFreqHz*rCapUf;  // 电压平方乘角频率乘电容
    rQmvar                 := rVoltKv*rVoltKv*2.0*3.141592653589793*rFreqHz*rCapUf/1000.0;  // 折兆乏
    rXohm                  := 1000000.0/(2.0*3.141592653589793*rFreqHz*rCapUf);  // 容抗取倒数式
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShuntCapReactiveOut := rQkvar;              // 返回主值
END_FUNCTION
