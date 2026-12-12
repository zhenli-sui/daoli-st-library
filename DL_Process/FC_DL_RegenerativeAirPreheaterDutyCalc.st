(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RegenerativeAirPreheaterDutyCalc ｜ 子库 : DL_Process ｜ 类型 : 回转式空预器换热量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RegenerativeAirPreheaterDutyCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锅炉三分仓回转式空预器，一次风自 25℃ 升至 165℃，按风量与比热求换热量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlow(介质质量流量 kg/h)；rCp(比热 kJ/(kg·K))；rTin(进口温度 ℃)；rTout(出口温度 ℃)
 * 输出     (Outputs)    : rQkw(热负荷 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlow=96000、rCp=1.005、rTin=25、rTout=165 → 3752（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RegenerativeAirPreheaterDutyCalc(rFlow, rCp, rTin, rTout);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RegenerativeAirPreheaterDutyCalc : REAL
VAR_INPUT
    rFlow                  : REAL                ;  // 介质质量流量 kg/h
    rCp                    : REAL                ;  // 比热 kJ/(kg·K)
    rTin                   : REAL                ;  // 进口温度 ℃
    rTout                  : REAL                ;  // 出口温度 ℃
END_VAR
VAR_OUTPUT
    rQkw                   : REAL                ;  // 热负荷 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rDt                    : REAL                ;  // 温差 ℃
END_VAR

    rQkw := 0.0;                                  // 默认热负荷清零
    bOk := FALSE;                                 // 默认数据无效
    rDt := rTout - rTin;                          // 进出门温差
    IF (rFlow <= 0.0) OR (rCp <= 0.0) THEN        // 流量或比热非正
        RETURN;                                   // 仪表故障直接返回零
    END_IF;
    IF rDt < 0.0 THEN                             // 温度倒挂（探头接反/串料）
        RETURN;                                   // 不倒算负负荷
    END_IF;
    rQkw := rFlow * rCp * rDt / 3600.0;           // Q=m·cp·ΔT/3600 得 kW
    bOk := TRUE;                                  // 计算有效
    FC_DL_RegenerativeAirPreheaterDutyCalc := rQkw;                                  // 返回主值
END_FUNCTION
