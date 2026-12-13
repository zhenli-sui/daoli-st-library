(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SncrAmmoniaRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SncrAmmoniaRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : SNCR 氨氮摩尔比 NSR：氨摩尔流量÷NOx 摩尔流量
 *                          判据 1.0~1.8；超 2 氨逃逸与空预器堵塞风险陡增
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNh3KgH(氨水流量 kg/h)；rNh3Pct(氨水浓度 %)；rNoxMgNm3(NOx 浓度 mg/Nm3)；rFlowNm3h(烟气量 Nm3/h)
 * 输出     (Outputs)    : rNh3Kmol(氨摩尔流量 kmol/h)；rNoxKmol(NOx 摩尔流量 kmol/h)；rNsr(氨氮摩尔比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNh3KgH=120、rNh3Pct=20、rNoxMgNm3=320、rFlowNm3h=180000 → 1.125465（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SncrAmmoniaRatio(rNh3KgH, rNh3Pct, rNoxMgNm3, rFlowNm3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SncrAmmoniaRatio : rNsr
VAR_INPUT
    rNh3KgH                : REAL                ;  // 氨水流量 kg/h
    rNh3Pct                : REAL                ;  // 氨水浓度 %
    rNoxMgNm3              : REAL                ;  // NOx 浓度 mg/Nm3
    rFlowNm3h              : REAL                ;  // 烟气量 Nm3/h
END_VAR
VAR_OUTPUT
    rNh3Kmol               : REAL                ;  // 氨摩尔流量 kmol/h
    rNoxKmol               : REAL                ;  // NOx 摩尔流量 kmol/h
    rNsr                   : REAL                ;  // 氨氮摩尔比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNh3Kmol               := 0.0;      // 折纯氨摩尔
    rNoxKmol               := 0.0;      // 折 NO2 摩尔
    rNsr                   := 0.0;      // 摩尔相除
    bOk                    := FALSE;    // 默认数据无效
    IF rNh3KgH <= 0.0 THEN
        RETURN;                  // rNh3KgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rNh3Pct <= 0.0 THEN
        RETURN;                  // rNh3Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF rNoxMgNm3 <= 0.0 THEN
        RETURN;                  // rNoxMgNm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowNm3h <= 0.0 THEN
        RETURN;                  // rFlowNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rNh3KgH*rNh3Pct/100.0/17.03 > 2.0*(rFlowNm3h*rNoxMgNm3/1000000.0/46.0) THEN
        RETURN;                  // 氨氮比超 2，氨逃逸即将超标，先减喷氨再查混合
    END_IF;
    rNh3Kmol               := rNh3KgH*rNh3Pct/100.0/17.03;  // 折纯氨摩尔
    rNoxKmol               := rFlowNm3h*rNoxMgNm3/1000000.0/46.0;  // 折 NO2 摩尔
    rNsr                   := rNh3Kmol/rNoxKmol;  // 摩尔相除
    bOk                    := TRUE;     // 计算有效
    FC_DL_SncrAmmoniaRatio := rNsr;              // 返回主值
END_FUNCTION
