(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoatingWeightGainCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药薄膜包衣
 * 功能 (Function)       :
 *   包衣增重换算：由喷液总量、溶液固含量与片芯批重算增重百分比、单片增重，
 *   并给出理论片重（用于称重剔除的设定值）。
 *   ① 增重的分母是**片芯（素片）质量**，不是成品质量，也不是片床总重（含包衣锅）；
 *   ② 喷液量必须乘固含量才是真正附着上去的聚合物，按喷液量算增重会高出 8~10 倍；
 *   ③ 单片增重 = 批增重 / 理论片数，理论片数由**片芯**单片重推出，
 *      用成品片重反推会形成循环依赖，算出来永远自洽、永远查不出错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《药品生产质量管理规范》
 *                         （2010 修订）附录一第 8 章包衣工序控制；
 *                         USP <1151> 第 5 节（增重与片重差异口径）；
 *                         设备手册典型增重区间 2%~5%（胃溶型）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 喷液量含损失，损失率单独入参，不做隐式扣除
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rCoreBatchKg  : 片芯（素片）批重 kg
//   rCoreMgEach   : 片芯单片重 mg
//   rSprayKg      : 实际喷加的包衣液总量 kg
//   rSolidsPct    : 包衣液固含量 %（胃溶型常用 8~12）
//   rLossPct      : 喷雾损失率 %（过喷、贴壁，典型 3~8）
// 输出：
//   rPolymerKg    : 实际附着聚合物质量 kg
//   rGainPct      : 增重百分比（相对片芯批重）
//   rGainMgEach   : 单片增重 mg
//   rTargetMgEach : 理论成品片重 mg
// 计算口径 / formula:
//   聚合物 = 喷液 × 固含量/100 × (1 − 损失/100)
//   片数 = 片芯批重×1e6 / 单片片重(mg)；增重% = 聚合物/片芯批重×100
// 调用示例 / usage:
//   bOk := FC_DL_CoatingWeightGainCalc(rCoreBatchKg := 120.0, rCoreMgEach := 250.0,
//            rSprayKg := 45.0, rSolidsPct := 10.0, rLossPct := 5.0,
//            rGainPct => rG, rGainMgEach => rE, rTargetMgEach => rT);
// 扫描周期 / 包衣结束时算一次；也可按 1 min 增量累积做在线增重
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CoatingWeightGainCalc : BOOL
VAR_INPUT
    rCoreBatchKg : REAL;
    rCoreMgEach  : REAL;
    rSprayKg     : REAL;
    rSolidsPct   : REAL;
    rLossPct     : REAL;
END_VAR
VAR_OUTPUT
    rPolymerKg    : REAL;
    rGainPct      : REAL;
    rGainMgEach   : REAL;
    rTargetMgEach : REAL;
    nErr          : INT;   // 0 正常 / 1 批重非法 / 2 片重非法 / 3 喷液量非法 / 4 固含量非法 / 5 损失率非法
END_VAR
VAR
    nTablets : REAL;
END_VAR

// 段 1｜预置
rPolymerKg := 0.0;
rGainPct := 0.0;
rGainMgEach := 0.0;
rTargetMgEach := 0.0;
nErr := 0;

// 段 2｜守卫
IF rCoreBatchKg <= 0.0 THEN
    nErr := 1;
    FC_DL_CoatingWeightGainCalc := FALSE;
    RETURN;
END_IF;
IF (rCoreMgEach <= 0.0) OR (rCoreMgEach > 5000.0) THEN
    nErr := 2;
    FC_DL_CoatingWeightGainCalc := FALSE;
    RETURN;
END_IF;
IF (rSprayKg < 0.0) OR (rSprayKg > rCoreBatchKg * 2.0) THEN
    nErr := 3;
    FC_DL_CoatingWeightGainCalc := FALSE;
    RETURN;
END_IF;
IF (rSolidsPct <= 0.0) OR (rSolidsPct > 60.0) THEN
    nErr := 4;
    FC_DL_CoatingWeightGainCalc := FALSE;
    RETURN;
END_IF;
IF (rLossPct < 0.0) OR (rLossPct >= 50.0) THEN
    nErr := 5;
    FC_DL_CoatingWeightGainCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜聚合物质量（喷液 → 固体 → 去损失）
rPolymerKg := rSprayKg * (rSolidsPct / 100.0) * (1.0 - rLossPct / 100.0);

// 段 4｜增重（分母为片芯批重）
rGainPct := rPolymerKg / rCoreBatchKg * 100.0;

// 段 5｜单片：片数由片芯单片重推出
nTablets := rCoreBatchKg * 1000000.0 / rCoreMgEach;
IF nTablets > 0.0 THEN
    rGainMgEach := rPolymerKg * 1000000.0 / nTablets;
    rTargetMgEach := rCoreMgEach + rGainMgEach;
ELSE
    nErr := 2;
    FC_DL_CoatingWeightGainCalc := FALSE;
    RETURN;
END_IF;
FC_DL_CoatingWeightGainCalc := TRUE;
END_FUNCTION
