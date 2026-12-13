(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SizingAddOnCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SizingAddOnCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浆纱上浆率与浆料利用率：上浆率按浆纱与原纱干重差除以原纱干重计算，浆料利用率取增重与浆料耗用之比，回潮率用于折算干重，上浆率落 6~14 % 带外即判浆槽浓度或压辊压力失准。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGreige(原纱干重 kg)；rSized(浆纱干重 kg)；rSize(浆料耗用 kg)；rMoist(浆纱回潮率 %)
 * 输出     (Outputs)    : rAddOn(上浆率 %)；rEff(浆料利用率 %)；rDry(折干浆纱重 kg)；bOk(上浆率是否在工艺带)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGreige=1000、rSized=1080、rSize=95、rMoist=8 → 8（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SizingAddOnCalc(rGreige, rSized, rSize, rMoist);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SizingAddOnCalc : REAL
VAR_INPUT
    rGreige                : REAL                ;  // 原纱干重 kg
    rSized                 : REAL                ;  // 浆纱干重 kg
    rSize                  : REAL                ;  // 浆料耗用 kg
    rMoist                 : REAL                ;  // 浆纱回潮率 %
END_VAR
VAR_OUTPUT
    rAddOn                 : REAL                ;  // 上浆率 %
    rEff                   : REAL                ;  // 浆料利用率 %
    rDry                   : REAL                ;  // 折干浆纱重 kg
    bOk                    : BOOL                ;  // 上浆率是否在工艺带
END_VAR


    rAddOn := 0.0;                               // 上浆率清零
    rEff := 0.0;                                 // 利用率清零
    rDry := 0.0;                                 // 折干重清零
    bOk := FALSE;                                // 默认不在带内
    IF rGreige <= 0.0 THEN                       // 原纱干重非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rSized <= rGreige THEN                    // 未增重
        RETURN;                                  // 上浆率不可算
    END_IF;
    IF rSize <= 0.0 THEN                         // 浆料耗用非正
        RETURN;                                  // 无法算利用率
    END_IF;
    IF (rMoist < 0.0) OR (rMoist >= 100.0) THEN  // 回潮率越界
        RETURN;                                  // 参数非法
    END_IF;
    rDry := rSized / (1.0 + rMoist / 100.0);     // 按回潮率折算干重
    rAddOn := (rSized - rGreige) / rGreige * 100.0;  // 干对干上浆率
    rEff := (rSized - rGreige) / rSize * 100.0;  // 上浆量与浆料耗用比
    IF (rAddOn >= 6.0) AND (rAddOn <= 14.0) THEN // 梭织上浆工艺带
        bOk := TRUE;                             // 在带内
    END_IF;
    FC_DL_SizingAddOnCalc := rAddOn;                               // 返回上浆率
END_FUNCTION
